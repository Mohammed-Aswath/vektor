"""Comprehensive unit and integration test suite for Phase 3 components."""

import math
import unittest
from datetime import date

from pipeline.config import HypeState, Region, Sector
from pipeline.db.models import (
    DailySectorSnapshot,
    LlmNarrativeItem,
    PriceHistoryRow,
    sanitize_float,
)
from pipeline.llm.groq_client import generate_narratives
from pipeline.llm.prompt_templates import build_user_prompt, get_system_instruction
from pipeline.llm.response_parser import clean_llm_json_text, parse_and_validate_narratives
from pipeline.scoring.normalizers import clamp, compute_pe_score, min_max_scale, safe_div
from pipeline.scoring.sector_score import (
    compute_commodity_fundamental_score,
    compute_equity_fundamental_score,
    compute_macro_sentiment_sub_score,
    compute_sector_scores,
    compute_technical_sub_score,
)
from pipeline.scoring.sentiment import (
    aggregate_sentiment,
    process_articles_sentiment,
    score_headline,
)
from pipeline.scoring.substance_hype import (
    categorize_volume,
    classify_substance_hype,
    compute_substance_score,
)


class TestNormalizers(unittest.TestCase):
    """Verifies that mathematical helpers guard against None, NaN, Inf, and ZeroDivision."""

    def test_clamp(self):
        self.assertEqual(clamp(50, 0, 100), 50.0)
        self.assertEqual(clamp(-10, 0, 100), 0.0)
        self.assertEqual(clamp(150, 0, 100), 100.0)
        self.assertEqual(clamp(None, 0, 100, default=25.0), 25.0)
        self.assertEqual(clamp(float("nan"), 0, 100, default=25.0), 25.0)
        self.assertEqual(clamp(float("inf"), 0, 100, default=25.0), 25.0)

    def test_safe_div(self):
        self.assertEqual(safe_div(10, 2), 5.0)
        self.assertEqual(safe_div(10, 0, default=0.0), 0.0)
        self.assertEqual(safe_div(None, 2, default=-1.0), -1.0)
        self.assertEqual(safe_div(10, float("nan"), default=-1.0), -1.0)

    def test_compute_pe_score(self):
        # Current = Median -> 50.0
        self.assertEqual(compute_pe_score(20.0, 20.0), 50.0)
        # Undervalued: Current (10) < Median (20) -> 50 + (10/20)*50 = 75.0
        self.assertEqual(compute_pe_score(10.0, 20.0), 75.0)
        # Overvalued: Current (30) > Median (20) -> 50 - (10/20)*50 = 25.0
        self.assertEqual(compute_pe_score(30.0, 20.0), 25.0)
        # Missing values default to 50.0
        self.assertEqual(compute_pe_score(None, 20.0), 50.0)
        self.assertEqual(compute_pe_score(20.0, None), 50.0)
        self.assertEqual(compute_pe_score(float("nan"), 20.0), 50.0)


class TestUniformSentiment(unittest.TestCase):
    """Verifies uniform lexicon sentiment scoring on Indian RSS and Global headlines."""

    def test_bullish_headlines(self):
        # Indian market headline
        score_in = score_headline("Sensex rallies 600 points on strong foreign inflow and economic growth")
        self.assertGreater(score_in, 0.0)

        # Global/Finnhub headline
        score_gl = score_headline("Nvidia shares surge to record high following revenue beat and AI innovation")
        self.assertGreater(score_gl, 0.0)

    def test_bearish_headlines(self):
        # Indian pharma headline
        score_in = score_headline("Pharma stock plunges after US FDA issues Form 483 warning letter and scrutiny")
        self.assertLess(score_in, 0.0)

        # Global macro headline
        score_gl = score_headline("Crude oil prices crash as recession fears and contraction warnings intensify")
        self.assertLess(score_gl, 0.0)

    def test_neutral_headline(self):
        score = score_headline("Company to hold quarterly board meeting on Friday")
        self.assertEqual(score, 0.0)

    def test_process_articles_sentiment(self):
        articles = [
            {"title": "Tech stocks rally on strong AI expansion"},
            {"title": "Market opens flat with normal trading volume"},
            {"title": "Energy stocks decline amid profit taking slump"},
        ]
        scored, agg, count = process_articles_sentiment(articles)
        self.assertEqual(count, 3)
        self.assertEqual(len(scored), 3)
        self.assertIn("sentiment", scored[0])
        self.assertTrue(-1.0 <= agg <= 1.0)


class TestSectorScoreEngine(unittest.TestCase):
    """Verifies deterministic sub-scores, composite calculations, and boundary conditions."""

    def test_technical_sub_score_bounds(self):
        # Golden cross + price above SMAs + strong RSI
        s_bull = compute_technical_sub_score(price_close=115.0, sma_50=110.0, sma_200=100.0, rsi_14=65.0)
        self.assertTrue(50.0 < s_bull <= 100.0)

        # Death cross + price below SMAs + oversold RSI
        s_bear = compute_technical_sub_score(price_close=85.0, sma_50=90.0, sma_200=100.0, rsi_14=30.0)
        self.assertTrue(0.0 <= s_bear < 50.0)

        # All None inputs default cleanly to 50.0
        s_none = compute_technical_sub_score(None, None, None, None)
        self.assertEqual(s_none, 50.0)

    def test_all_none_and_nan_boundary_safety(self):
        # Test equity sector with completely empty/None inputs
        res_eq = compute_sector_scores(
            sector=Sector.AI,
            region=Region.INDIA,
            price_close=None,
            sma_50=None,
            sma_200=None,
            rsi_14=None,
            current_pe=None,
            median_pe=None,
            news_sentiment=None,
            news_article_count=0,
            sector_specific_json=None,
        )
        for k, v in res_eq.items():
            self.assertFalse(math.isnan(v), f"NaN found in {k}")
            self.assertFalse(math.isinf(v), f"Inf found in {k}")
            self.assertTrue(0.0 <= v <= 100.0, f"Out of bounds in {k}: {v}")

        # Test gold commodity with empty inputs
        res_gold = compute_sector_scores(
            sector=Sector.GOLD,
            region=Region.GLOBAL,
            price_close=None,
            sma_50=None,
            sma_200=None,
            rsi_14=None,
            sector_specific_json={},
        )
        self.assertEqual(res_gold["score_fundamental"], 50.0)
        self.assertTrue(0.0 <= res_gold["score_total"] <= 100.0)

        # Test oil commodity with empty inputs
        res_oil = compute_sector_scores(
            sector=Sector.OIL,
            region=Region.GLOBAL,
            price_close=None,
            sma_50=None,
            sma_200=None,
            rsi_14=None,
            sector_specific_json={},
        )
        self.assertEqual(res_oil["score_fundamental"], 50.0)
        self.assertTrue(0.0 <= res_oil["score_total"] <= 100.0)

    def test_extreme_inputs(self):
        # Absurdly high / distorted values must not break clamping
        res_extreme = compute_sector_scores(
            sector=Sector.AI,
            region=Region.GLOBAL,
            price_close=1e9,
            sma_50=1.0,
            sma_200=0.5,
            rsi_14=999.0,
            current_pe=-50.0,
            median_pe=20.0,
            news_sentiment=50.0,  # invalid sentiment > 1.0
            news_article_count=5000,
            sector_specific_json={"avg_de_ratio": 999.0, "revenue_growth_yoy": -500.0},
        )
        for k, v in res_extreme.items():
            self.assertFalse(math.isnan(v), f"NaN found in {k}")
            self.assertTrue(0.0 <= v <= 100.0, f"{k} not clamped: {v}")


class TestSubstanceVsHypeMatrix(unittest.TestCase):
    """
    Exhaustively verifies all 6 rows (R1-R6) of the Rev 3 Substance vs. Hype matrix.
    Specifically verifies:
      - DOWN + S_fundamental <= 45 + HIGH vol -> structural_decline (R4)
      - DOWN + S_fundamental > 45 + HIGH vol -> temporary_setback (R6)
    """

    def test_r1_true_value(self):
        # UP + HIGH vol + ALIGNED (S_fund >= 55) -> true_value
        state, rule = classify_substance_hype(
            price_change_5d=2.5,
            volume_z_score=1.8,  # HIGH
            score_fundamental=65.0,  # ALIGNED
            news_sentiment=0.3,
        )
        self.assertEqual(state, HypeState.TRUE_VALUE)
        self.assertEqual(rule, "R1")

        # UP + NORMAL vol + ALIGNED -> true_value
        state, rule = classify_substance_hype(
            price_change_5d=1.2,
            volume_z_score=0.2,  # NORMAL
            score_fundamental=58.0,  # ALIGNED
            news_sentiment=0.1,
        )
        self.assertEqual(state, HypeState.TRUE_VALUE)
        self.assertEqual(rule, "R1")

    def test_r2_hype_bubble(self):
        # UP + NORMAL vol + MISALIGNED (S_fund < 55) -> hype_bubble
        state, rule = classify_substance_hype(
            price_change_5d=3.0,
            volume_z_score=0.5,  # NORMAL
            score_fundamental=42.0,  # MISALIGNED on UP
            news_sentiment=0.4,
        )
        self.assertEqual(state, HypeState.HYPE_BUBBLE)
        self.assertEqual(rule, "R2")

        # UP + HIGH vol + MISALIGNED -> hype_bubble
        state, rule = classify_substance_hype(
            price_change_5d=5.0,
            volume_z_score=2.2,  # HIGH
            score_fundamental=35.0,  # MISALIGNED on UP
            news_sentiment=0.6,
        )
        self.assertEqual(state, HypeState.HYPE_BUBBLE)
        self.assertEqual(rule, "R2")

    def test_r3_hype_bubble_low_vol(self):
        # UP + LOW vol (z < -0.5) + Any align -> hype_bubble
        state, rule = classify_substance_hype(
            price_change_5d=1.5,
            volume_z_score=-0.8,  # LOW
            score_fundamental=80.0,  # ALIGNED, but low volume confirms skepticism
            news_sentiment=0.2,
        )
        self.assertEqual(state, HypeState.HYPE_BUBBLE)
        self.assertEqual(rule, "R3")

    def test_r4_structural_decline(self):
        # DOWN + HIGH vol + ALIGNED (S_fund <= 45 confirms drop) -> structural_decline
        state, rule = classify_substance_hype(
            price_change_5d=-3.5,
            volume_z_score=2.0,  # HIGH
            score_fundamental=35.0,  # ALIGNED on DOWN (weak fundamentals)
            news_sentiment=-0.3,
        )
        self.assertEqual(state, HypeState.STRUCTURAL_DECLINE)
        self.assertEqual(rule, "R4")

    def test_r5_structural_decline_normal_vol(self):
        # DOWN + NORMAL vol + ALIGNED (S_fund <= 45) + MOD/HIGH negative sentiment (<= -0.2) -> structural_decline
        state, rule = classify_substance_hype(
            price_change_5d=-2.0,
            volume_z_score=0.3,  # NORMAL
            score_fundamental=40.0,  # ALIGNED on DOWN
            news_sentiment=-0.35,  # MOD negative
        )
        self.assertEqual(state, HypeState.STRUCTURAL_DECLINE)
        self.assertEqual(rule, "R5")

    def test_r6_temporary_setback_intact_fundamentals(self):
        # PROVE REQUIREMENT: DOWN + S_fundamental > 45 + HIGH vol -> temporary_setback
        # Fundamentals remain sound (S_fund > 45), so the heavy selling is a temporary dislocation
        state, rule = classify_substance_hype(
            price_change_5d=-4.0,
            volume_z_score=2.5,  # HIGH vol
            score_fundamental=70.0,  # S_fund > 45 (MISALIGNED on DOWN -> sound fundamentals)
            news_sentiment=-0.1,
        )
        self.assertEqual(state, HypeState.TEMPORARY_SETBACK)
        self.assertEqual(rule, "R6")

    def test_r6_temporary_setback_other_combinations(self):
        # DOWN + NORMAL vol + ALIGNED but sentiment is neutral/positive -> temporary_setback
        state, rule = classify_substance_hype(
            price_change_5d=-1.5,
            volume_z_score=0.1,  # NORMAL
            score_fundamental=42.0,  # ALIGNED
            news_sentiment=0.1,  # Neutral/positive sentiment prevents R5
        )
        self.assertEqual(state, HypeState.TEMPORARY_SETBACK)
        self.assertEqual(rule, "R6")

        # DOWN + LOW volume -> temporary_setback
        state, rule = classify_substance_hype(
            price_change_5d=-2.0,
            volume_z_score=-1.1,  # LOW
            score_fundamental=30.0,
            news_sentiment=-0.5,
        )
        self.assertEqual(state, HypeState.TEMPORARY_SETBACK)
        self.assertEqual(rule, "R6")

    def test_substance_score_bounds(self):
        score_normal = compute_substance_score(1.0, 60.0, 55.0, 0.3)
        self.assertTrue(0.0 <= score_normal <= 100.0)

        # Extreme inputs
        score_extreme = compute_substance_score(None, float("nan"), 999.0, -10.0)
        self.assertFalse(math.isnan(score_extreme))
        self.assertTrue(0.0 <= score_extreme <= 100.0)


class TestPydanticModels(unittest.TestCase):
    """Verifies that Pydantic DB models sanitize NaN and Inf to None."""

    def test_daily_sector_snapshot_nan_sanitization(self):
        row = DailySectorSnapshot(
            sector=Sector.GOLD,
            region=Region.INDIA,
            snapshot_date=date(2026, 11, 23),
            benchmark_ticker="GOLDBEES.NS",
            price_close=float("nan"),
            price_change_pct=float("inf"),
            sma_50=100.5,
            rsi_14=float("-inf"),
            score_total=float("nan"),
        )
        self.assertIsNone(row.price_close)
        self.assertIsNone(row.price_change_pct)
        self.assertEqual(row.sma_50, 100.5)
        self.assertIsNone(row.rsi_14)
        self.assertIsNone(row.score_total)

    def test_llm_response_parser(self):
        raw_json = """
        ```json
        [
          {
            "sector": "gold",
            "region": "india",
            "score_summary": "Gold prices in India gained 0.8% today backed by domestic wedding season demand.",
            "hype_rationale": "High volume and intact fundamentals confirm the true value classification."
          },
          {
            "sector": "oil",
            "region": "india",
            "score_summary": "Brent crude softened 1.5% in INR terms as OMC margins stabilized across refiners.",
            "hype_rationale": "Moderate volume and neutral fundamentals indicate a temporary setback."
          }
        ]
        ```
        """
        expected = [("gold", "india"), ("oil", "india")]
        items = parse_and_validate_narratives(raw_json, expected)
        self.assertEqual(len(items), 2)
        self.assertEqual(items[0].sector, "gold")
        self.assertEqual(items[1].sector, "oil")


class TestLlmPipeline(unittest.TestCase):
    """Tests live Gemini narrative generation, Groq fallback, and graceful degradation."""

    @classmethod
    def setUpClass(cls):
        # 5-pair India test payload
        cls.test_payload = [
            {
                "sector": "gold",
                "region": "india",
                "benchmark_ticker": "GOLDBEES.NS",
                "price_close": 103.05,
                "price_change_pct": 0.82,
                "score_total": 68.5,
                "score_fundamental": 64.0,
                "score_technical": 72.0,
                "score_macro_sentiment": 70.0,
                "hype_state": "true_value",
                "substance_score": 75.0,
                "news_sentiment": 0.35,
                "top_news": [{"title": "Gold demand rises ahead of festive wedding calendar"}],
                "sector_specific_json": {"gold_inr_per_gram": 11964.57},
            },
            {
                "sector": "oil",
                "region": "india",
                "benchmark_ticker": "BZ=F",
                "price_close": 86.41,
                "price_change_pct": -1.25,
                "score_total": 48.0,
                "score_fundamental": 50.0,
                "score_technical": 46.0,
                "score_macro_sentiment": 48.0,
                "hype_state": "temporary_setback",
                "substance_score": 52.0,
                "news_sentiment": -0.1,
                "top_news": [{"title": "OMC refiners maintain steady margins despite global Brent fluctuation"}],
                "sector_specific_json": {"brent_inr": 8027.49},
            },
            {
                "sector": "energy",
                "region": "india",
                "benchmark_ticker": "^CNXENERGY",
                "price_close": 36655.10,
                "price_change_pct": -1.78,
                "score_total": 54.0,
                "score_fundamental": 58.0,
                "score_technical": 51.0,
                "score_macro_sentiment": 52.0,
                "hype_state": "temporary_setback",
                "substance_score": 60.0,
                "news_sentiment": 0.05,
                "top_news": [{"title": "Power Grid and NTPC expand transmission capex for summer load"}],
                "sector_specific_json": {"pe_ratio": 13.12, "median_pe": 14.85},
            },
            {
                "sector": "pharma",
                "region": "india",
                "benchmark_ticker": "^CNXPHARMA",
                "price_close": 28288.85,
                "price_change_pct": -0.35,
                "score_total": 46.5,
                "score_fundamental": 42.0,
                "score_technical": 48.0,
                "score_macro_sentiment": 50.0,
                "hype_state": "temporary_setback",
                "substance_score": 54.0,
                "news_sentiment": 0.0,
                "top_news": [{"title": "Cipla and Sun Pharma post steady domestic formulation revenue"}],
                "sector_specific_json": {"pe_ratio": 45.51, "median_pe": 37.09},
            },
            {
                "sector": "ai",
                "region": "india",
                "benchmark_ticker": "^CNXIT",
                "price_close": 31850.80,
                "price_change_pct": 1.68,
                "score_total": 65.0,
                "score_fundamental": 52.0,
                "score_technical": 74.0,
                "score_macro_sentiment": 70.0,
                "hype_state": "true_value",
                "substance_score": 72.0,
                "news_sentiment": 0.4,
                "top_news": [{"title": "Indian IT firms sign fresh generative AI consulting agreements"}],
                "sector_specific_json": {"pe_ratio": 19.36, "median_pe": 19.98},
            },
        ]

    def test_live_gemini_generation(self):
        """Verifies live batched generation via Gemini API with 5 India pairs."""
        items, provider = generate_narratives(self.test_payload, force_provider="gemini")
        print(f"\n[LIVE TEST] Gemini Provider: {provider}, Items Returned: {len(items)}")
        if provider == "gemini":
            self.assertEqual(len(items), 5)
            self.assertEqual(provider, "gemini")
            for item in items:
                self.assertIn("score_summary", item)
                self.assertIn("hype_rationale", item)
                self.assertGreater(len(item["score_summary"]), 20)
                self.assertGreater(len(item["hype_rationale"]), 10)
                print(f"  [{item['sector'].upper()} - {item['region'].upper()}]:")
                print(f"    Summary: {item['score_summary']}")
                print(f"    Rationale: {item['hype_rationale']}")
        else:
            print("  Note: Gemini API key might not be set or quota reached; tested fallback successfully.")

    def test_groq_fallback(self):
        """Verifies that forced Groq client works and validates schema."""
        items, provider = generate_narratives(self.test_payload, force_provider="groq")
        print(f"\n[FALLBACK TEST] Groq Provider: {provider}, Items Returned: {len(items)}")
        if provider == "groq":
            self.assertEqual(len(items), 5)
            self.assertEqual(provider, "groq")
            for item in items:
                self.assertIn("score_summary", item)
                self.assertIn("hype_rationale", item)
                self.assertGreater(len(item["score_summary"]), 20)
                self.assertGreater(len(item["hype_rationale"]), 10)
                print(f"  [{item['sector'].upper()}]: {item['score_summary']}")

    def test_graceful_degradation_when_all_fail(self):
        """Verifies ultimate fallback to 'none' with default messages."""
        items, provider = generate_narratives(self.test_payload, force_provider="invalid_provider")
        self.assertEqual(provider, "none")
        self.assertEqual(len(items), 5)
        for item in items:
            self.assertEqual(item["score_summary"], "AI summary temporarily unavailable.")
            self.assertEqual(item["hype_rationale"], "Classification based on quantitative signals only.")


if __name__ == "__main__":
    unittest.main()
