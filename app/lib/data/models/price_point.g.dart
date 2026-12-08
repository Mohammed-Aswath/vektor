// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'price_point.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$PricePointImpl _$$PricePointImplFromJson(Map<String, dynamic> json) =>
    _$PricePointImpl(
      id: (json['id'] as num?)?.toInt(),
      sector: json['sector'] as String,
      region: json['region'] as String,
      tradeDate: DateTime.parse(json['trade_date'] as String),
      ticker: json['ticker'] as String,
      open: (json['open'] as num?)?.toDouble(),
      high: (json['high'] as num?)?.toDouble(),
      low: (json['low'] as num?)?.toDouble(),
      close: (json['close'] as num).toDouble(),
      volume: (json['volume'] as num?)?.toInt(),
      sma50: (json['sma_50'] as num?)?.toDouble(),
      sma200: (json['sma_200'] as num?)?.toDouble(),
      rsi14: (json['rsi_14'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$$PricePointImplToJson(_$PricePointImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sector': instance.sector,
      'region': instance.region,
      'trade_date': instance.tradeDate.toIso8601String(),
      'ticker': instance.ticker,
      'open': instance.open,
      'high': instance.high,
      'low': instance.low,
      'close': instance.close,
      'volume': instance.volume,
      'sma_50': instance.sma50,
      'sma_200': instance.sma200,
      'rsi_14': instance.rsi14,
    };
