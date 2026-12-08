// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sector_snapshot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SectorSnapshotImpl _$$SectorSnapshotImplFromJson(Map<String, dynamic> json) =>
    _$SectorSnapshotImpl(
      id: (json['id'] as num?)?.toInt(),
      sector: json['sector'] as String,
      region: json['region'] as String,
      snapshotDate: DateTime.parse(json['snapshot_date'] as String),
      benchmarkTicker: json['benchmark_ticker'] as String,
      priceClose: (json['price_close'] as num?)?.toDouble(),
      priceChangePct: (json['price_change_pct'] as num?)?.toDouble(),
      volume: (json['volume'] as num?)?.toInt(),
      volumeSma20: (json['volume_sma20'] as num?)?.toInt(),
      sma50: (json['sma_50'] as num?)?.toDouble(),
      sma200: (json['sma_200'] as num?)?.toDouble(),
      rsi14: (json['rsi_14'] as num?)?.toDouble(),
      peRatio: (json['pe_ratio'] as num?)?.toDouble(),
      marketCapB: (json['market_cap_b'] as num?)?.toDouble(),
      sectorSpecificJson:
          json['sector_specific_json'] as Map<String, dynamic>? ?? const {},
      newsSentiment: (json['news_sentiment'] as num?)?.toDouble(),
      newsArticleCount: (json['news_article_count'] as num?)?.toInt() ?? 0,
      scoreFundamental: (json['score_fundamental'] as num?)?.toDouble(),
      scoreTechnical: (json['score_technical'] as num?)?.toDouble(),
      scoreMacroSentiment: (json['score_macro_sentiment'] as num?)?.toDouble(),
      scoreTotal: (json['score_total'] as num?)?.toDouble(),
      hypeState: json['hype_state'] as String?,
      substanceScore: (json['substance_score'] as num?)?.toDouble(),
      llmSummary: json['llm_summary'] as String?,
      llmHypeRationale: json['llm_hype_rationale'] as String?,
      llmProvider: json['llm_provider'] as String?,
      pipelineRunId: json['pipeline_run_id'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$$SectorSnapshotImplToJson(
        _$SectorSnapshotImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sector': instance.sector,
      'region': instance.region,
      'snapshot_date': instance.snapshotDate.toIso8601String(),
      'benchmark_ticker': instance.benchmarkTicker,
      'price_close': instance.priceClose,
      'price_change_pct': instance.priceChangePct,
      'volume': instance.volume,
      'volume_sma20': instance.volumeSma20,
      'sma_50': instance.sma50,
      'sma_200': instance.sma200,
      'rsi_14': instance.rsi14,
      'pe_ratio': instance.peRatio,
      'market_cap_b': instance.marketCapB,
      'sector_specific_json': instance.sectorSpecificJson,
      'news_sentiment': instance.newsSentiment,
      'news_article_count': instance.newsArticleCount,
      'score_fundamental': instance.scoreFundamental,
      'score_technical': instance.scoreTechnical,
      'score_macro_sentiment': instance.scoreMacroSentiment,
      'score_total': instance.scoreTotal,
      'hype_state': instance.hypeState,
      'substance_score': instance.substanceScore,
      'llm_summary': instance.llmSummary,
      'llm_hype_rationale': instance.llmHypeRationale,
      'llm_provider': instance.llmProvider,
      'pipeline_run_id': instance.pipelineRunId,
      'created_at': instance.createdAt?.toIso8601String(),
    };
