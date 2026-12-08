"""RSS feed fetcher for Indian financial news and Global sector/FDA feeds.

Parses feeds with feedparser, tags articles with (sector, region), deduplicates by URL,
and truncates summary snippets to 200 characters.
"""

import datetime
import html
import re
from typing import Dict, List, Any, Optional

import feedparser
from pipeline.config import RSS_FEEDS, Sector, Region
from pipeline.utils.logger import logger
from pipeline.utils.retry import standard_retry


# Keyword patterns for auto-classifying general market headlines into sectors
SECTOR_KEYWORD_PATTERNS = {
    Sector.GOLD: re.compile(r"\b(gold|bullion|sovereign gold|goldbees|mcx gold|yellow metal|silver)\b", re.IGNORECASE),
    Sector.OIL: re.compile(r"\b(crude|oil|brent|wti|petroleum|fuel|diesel|petrol|omc|ioc|bpcl|hpcl|opec|refin)\b", re.IGNORECASE),
    Sector.ENERGY: re.compile(r"\b(energy|power|solar|renewable|green energy|ntpc|tata power|adani green|electricity|grid|wind)\b", re.IGNORECASE),
    Sector.PHARMA: re.compile(r"\b(pharma|drug|fda|form 483|medicine|biotech|clinical trial|sun pharma|cipla|dr reddy|lilly|pfizer|healthcare)\b", re.IGNORECASE),
    Sector.AI: re.compile(r"\b(ai|artificial intelligence|tech|it spend|software|semiconductor|nvidia|chip|cloud|gpu|tcs|infosys|machine learning|genai)\b", re.IGNORECASE),
}


def _clean_text(text: Optional[str]) -> str:
    """Strips HTML tags, unescapes HTML entities, and removes excess whitespace."""
    if not text:
        return ""
    # Strip HTML tags
    clean = re.sub(r"<[^>]+>", " ", text)
    # Unescape entities
    clean = html.unescape(clean)
    # Collapse whitespace
    return " ".join(clean.split()).strip()


def classify_headline_sector(title: str, summary: str = "", default_sector: Optional[Sector] = None) -> Optional[Sector]:
    """Matches headline text against sector keywords, or returns default if specified."""
    if default_sector:
        return default_sector

    combined = f"{title} {summary}"
    for sector, pattern in SECTOR_KEYWORD_PATTERNS.items():
        if pattern.search(combined):
            return sector

    return None


@standard_retry
def parse_single_feed(feed_id: str, config: Dict[str, Any]) -> List[Dict[str, Any]]:
    """Parses a single RSS feed and extracts standardized article dicts."""
    url = config["url"]
    region = config["region"]
    default_sector = config.get("default_sector")

    logger.info("Parsing RSS feed [%s]: %s", feed_id, url)
    try:
        # User-agent header to avoid bot blocking on financial news feeds
        parsed = feedparser.parse(
            url,
            agent="Mozilla/5.0 (Windows NT 10.0; Win64; x64) SectorIntelligenceBot/1.0",
        )

        articles = []
        for entry in parsed.entries:
            title = _clean_text(entry.get("title", ""))
            link = entry.get("link", "").strip()
            if not title or not link:
                continue

            summary = _clean_text(entry.get("summary", "") or entry.get("description", ""))
            sector = classify_headline_sector(title, summary, default_sector)

            # Date extraction
            published_date = datetime.date.today().strftime("%Y-%m-%d")
            if hasattr(entry, "published_parsed") and entry.published_parsed:
                try:
                    published_date = datetime.date(
                        entry.published_parsed.tm_year,
                        entry.published_parsed.tm_mon,
                        entry.published_parsed.tm_mday,
                    ).strftime("%Y-%m-%d")
                except Exception:
                    pass

            articles.append({
                "title": title,
                "url": link,
                "source_name": feed_id.replace("_", " ").title(),
                "published_date": published_date,
                "summary_snippet": summary[:200].strip(),
                "region": region.value,
                "sector": sector.value if sector else None,
            })

        return articles
    except Exception as e:
        logger.warning("Failed parsing RSS feed [%s]: %s", feed_id, e)
        return []


def fetch_all_rss_feeds() -> Dict[str, Any]:
    """
    Parses all configured RSS feeds (India & Global), deduplicates by URL,
    and returns a list of unique articles along with per-sector filtered counts.
    """
    seen_urls = set()
    all_articles = []

    for feed_id, cfg in RSS_FEEDS.items():
        articles = parse_single_feed(feed_id, cfg)
        for art in articles:
            if art["url"] not in seen_urls:
                seen_urls.add(art["url"])
                all_articles.append(art)

    # Group by (sector, region)
    grouped: Dict[str, List[Dict[str, Any]]] = {}
    for art in all_articles:
        sec = art.get("sector")
        reg = art.get("region")
        if sec and reg:
            key = f"{sec}_{reg}"
            grouped.setdefault(key, []).append(art)

    logger.info("Total unique RSS articles parsed: %d across %d sector groups", len(all_articles), len(grouped))
    return {
        "articles": all_articles,
        "grouped": grouped,
        "total_count": len(all_articles),
    }


if __name__ == "__main__":
    print("Testing rss_fetcher...")
    feed_results = fetch_all_rss_feeds()
    print(f"\nTotal unique articles parsed: {feed_results['total_count']}")

    print("\nSample parsed headlines by sector group:")
    for group_key, arts in list(feed_results["grouped"].items())[:5]:
        print(f"\nGroup [{group_key.upper()}] ({len(arts)} articles):")
        for a in arts[:2]:
            print(f"  - [{a['source_name']}] {a['title'][:80]}... ({a['published_date']})")

    # Specifically verify FDA RSS feeds parsed
    fda_arts = [a for a in feed_results["articles"] if "Fda" in a["source_name"]]
    print(f"\nFDA RSS Feeds parsed: {len(fda_arts)} articles.")
    if fda_arts:
        print(f"  Sample FDA Notice: {fda_arts[0]['title'][:90]}...")

    assert feed_results["total_count"] > 0, "Should have parsed at least 1 article from live feeds"
    print("\nrss_fetcher smoke test PASSED successfully!")
