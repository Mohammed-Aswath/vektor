// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'macro_indicator.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MacroIndicatorImpl _$$MacroIndicatorImplFromJson(Map<String, dynamic> json) =>
    _$MacroIndicatorImpl(
      id: (json['id'] as num?)?.toInt(),
      indicatorCode: json['indicator_code'] as String,
      observationDate: DateTime.parse(json['observation_date'] as String),
      value: (json['value'] as num).toDouble(),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$$MacroIndicatorImplToJson(
        _$MacroIndicatorImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'indicator_code': instance.indicatorCode,
      'observation_date': instance.observationDate.toIso8601String(),
      'value': instance.value,
      'created_at': instance.createdAt?.toIso8601String(),
    };
