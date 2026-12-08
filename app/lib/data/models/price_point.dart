import 'package:freezed_annotation/freezed_annotation.dart';

part 'price_point.freezed.dart';
part 'price_point.g.dart';

@freezed
class PricePoint with _$PricePoint {
  const PricePoint._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PricePoint({
    int? id,
    required String sector,
    required String region,
    required DateTime tradeDate,
    required String ticker,
    double? open,
    double? high,
    double? low,
    required double close,
    int? volume,
    @JsonKey(name: 'sma_50') double? sma50,
    @JsonKey(name: 'sma_200') double? sma200,
    @JsonKey(name: 'rsi_14') double? rsi14,
  }) = _PricePoint;

  factory PricePoint.fromJson(Map<String, dynamic> json) => _$PricePointFromJson(json);
}
