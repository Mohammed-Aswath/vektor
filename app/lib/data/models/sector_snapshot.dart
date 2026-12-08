import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/utils/formatters.dart';

part 'sector_snapshot.freezed.dart';
part 'sector_snapshot.g.dart';

@freezed
class SectorSnapshot with _$SectorSnapshot {
  const SectorSnapshot._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory SectorSnapshot({
    int? id,
    required String sector,
    required String region,
    required DateTime snapshotDate,
    required String benchmarkTicker,
    double? priceClose,
    double? priceChangePct,
    int? volume,
    @JsonKey(name: 'volume_sma20') int? volumeSma20,
    @JsonKey(name: 'sma_50') double? sma50,
    @JsonKey(name: 'sma_200') double? sma200,
    @JsonKey(name: 'rsi_14') double? rsi14,
    double? peRatio,
    double? marketCapB,
    @Default({}) Map<String, dynamic> sectorSpecificJson,
    double? newsSentiment,
    @Default(0) int newsArticleCount,
    double? scoreFundamental,
    double? scoreTechnical,
    double? scoreMacroSentiment,
    double? scoreTotal,
    String? hypeState,
    double? substanceScore,
    String? llmSummary,
    String? llmHypeRationale,
    String? llmProvider,
    String? pipelineRunId,
    DateTime? createdAt,
  }) = _SectorSnapshot;

  factory SectorSnapshot.fromJson(Map<String, dynamic> json) => _$SectorSnapshotFromJson(json);

  // Helper getters
  Sector get sectorEnum => Sector.fromId(sector);
  Region get regionEnum => Region.fromId(region);
  HypeState get hypeStateEnum => HypeState.fromId(hypeState);

  double? get goldInrPerGram {
    final val = sectorSpecificJson['gold_inr_per_gram'];
    if (val is num) return val.toDouble();
    return null;
  }

  double? get brentInr {
    final val = sectorSpecificJson['brent_inr'];
    if (val is num) return val.toDouble();
    return null;
  }

  double? get usdInr {
    final val = sectorSpecificJson['usd_inr'];
    if (val is num) return val.toDouble();
    return null;
  }

  String formatDisplayPrice() {
    final isIndia = regionEnum == Region.india;
    if (isIndia && sectorEnum == Sector.gold && goldInrPerGram != null) {
      return '₹${goldInrPerGram!.toStringAsFixed(1)}/g';
    }
    if (isIndia && sectorEnum == Sector.oil && brentInr != null) {
      return '₹${brentInr!.toStringAsFixed(0)}/bbl';
    }
    final useInrCurrency = isIndia && benchmarkTicker != 'BZ=F';
    return Formatters.formatCurrency(priceClose, isIndia: useInrCurrency);
  }
}
