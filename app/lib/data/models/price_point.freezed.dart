// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'price_point.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

PricePoint _$PricePointFromJson(Map<String, dynamic> json) {
  return _PricePoint.fromJson(json);
}

/// @nodoc
mixin _$PricePoint {
  int? get id => throw _privateConstructorUsedError;
  String get sector => throw _privateConstructorUsedError;
  String get region => throw _privateConstructorUsedError;
  DateTime get tradeDate => throw _privateConstructorUsedError;
  String get ticker => throw _privateConstructorUsedError;
  double? get open => throw _privateConstructorUsedError;
  double? get high => throw _privateConstructorUsedError;
  double? get low => throw _privateConstructorUsedError;
  double get close => throw _privateConstructorUsedError;
  int? get volume => throw _privateConstructorUsedError;
  @JsonKey(name: 'sma_50')
  double? get sma50 => throw _privateConstructorUsedError;
  @JsonKey(name: 'sma_200')
  double? get sma200 => throw _privateConstructorUsedError;
  @JsonKey(name: 'rsi_14')
  double? get rsi14 => throw _privateConstructorUsedError;

  /// Serializes this PricePoint to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of PricePoint
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $PricePointCopyWith<PricePoint> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $PricePointCopyWith<$Res> {
  factory $PricePointCopyWith(
          PricePoint value, $Res Function(PricePoint) then) =
      _$PricePointCopyWithImpl<$Res, PricePoint>;
  @useResult
  $Res call(
      {int? id,
      String sector,
      String region,
      DateTime tradeDate,
      String ticker,
      double? open,
      double? high,
      double? low,
      double close,
      int? volume,
      @JsonKey(name: 'sma_50') double? sma50,
      @JsonKey(name: 'sma_200') double? sma200,
      @JsonKey(name: 'rsi_14') double? rsi14});
}

/// @nodoc
class _$PricePointCopyWithImpl<$Res, $Val extends PricePoint>
    implements $PricePointCopyWith<$Res> {
  _$PricePointCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of PricePoint
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? sector = null,
    Object? region = null,
    Object? tradeDate = null,
    Object? ticker = null,
    Object? open = freezed,
    Object? high = freezed,
    Object? low = freezed,
    Object? close = null,
    Object? volume = freezed,
    Object? sma50 = freezed,
    Object? sma200 = freezed,
    Object? rsi14 = freezed,
  }) {
    return _then(_value.copyWith(
      id: freezed == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int?,
      sector: null == sector
          ? _value.sector
          : sector // ignore: cast_nullable_to_non_nullable
              as String,
      region: null == region
          ? _value.region
          : region // ignore: cast_nullable_to_non_nullable
              as String,
      tradeDate: null == tradeDate
          ? _value.tradeDate
          : tradeDate // ignore: cast_nullable_to_non_nullable
              as DateTime,
      ticker: null == ticker
          ? _value.ticker
          : ticker // ignore: cast_nullable_to_non_nullable
              as String,
      open: freezed == open
          ? _value.open
          : open // ignore: cast_nullable_to_non_nullable
              as double?,
      high: freezed == high
          ? _value.high
          : high // ignore: cast_nullable_to_non_nullable
              as double?,
      low: freezed == low
          ? _value.low
          : low // ignore: cast_nullable_to_non_nullable
              as double?,
      close: null == close
          ? _value.close
          : close // ignore: cast_nullable_to_non_nullable
              as double,
      volume: freezed == volume
          ? _value.volume
          : volume // ignore: cast_nullable_to_non_nullable
              as int?,
      sma50: freezed == sma50
          ? _value.sma50
          : sma50 // ignore: cast_nullable_to_non_nullable
              as double?,
      sma200: freezed == sma200
          ? _value.sma200
          : sma200 // ignore: cast_nullable_to_non_nullable
              as double?,
      rsi14: freezed == rsi14
          ? _value.rsi14
          : rsi14 // ignore: cast_nullable_to_non_nullable
              as double?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$PricePointImplCopyWith<$Res>
    implements $PricePointCopyWith<$Res> {
  factory _$$PricePointImplCopyWith(
          _$PricePointImpl value, $Res Function(_$PricePointImpl) then) =
      __$$PricePointImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int? id,
      String sector,
      String region,
      DateTime tradeDate,
      String ticker,
      double? open,
      double? high,
      double? low,
      double close,
      int? volume,
      @JsonKey(name: 'sma_50') double? sma50,
      @JsonKey(name: 'sma_200') double? sma200,
      @JsonKey(name: 'rsi_14') double? rsi14});
}

/// @nodoc
class __$$PricePointImplCopyWithImpl<$Res>
    extends _$PricePointCopyWithImpl<$Res, _$PricePointImpl>
    implements _$$PricePointImplCopyWith<$Res> {
  __$$PricePointImplCopyWithImpl(
      _$PricePointImpl _value, $Res Function(_$PricePointImpl) _then)
      : super(_value, _then);

  /// Create a copy of PricePoint
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? sector = null,
    Object? region = null,
    Object? tradeDate = null,
    Object? ticker = null,
    Object? open = freezed,
    Object? high = freezed,
    Object? low = freezed,
    Object? close = null,
    Object? volume = freezed,
    Object? sma50 = freezed,
    Object? sma200 = freezed,
    Object? rsi14 = freezed,
  }) {
    return _then(_$PricePointImpl(
      id: freezed == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int?,
      sector: null == sector
          ? _value.sector
          : sector // ignore: cast_nullable_to_non_nullable
              as String,
      region: null == region
          ? _value.region
          : region // ignore: cast_nullable_to_non_nullable
              as String,
      tradeDate: null == tradeDate
          ? _value.tradeDate
          : tradeDate // ignore: cast_nullable_to_non_nullable
              as DateTime,
      ticker: null == ticker
          ? _value.ticker
          : ticker // ignore: cast_nullable_to_non_nullable
              as String,
      open: freezed == open
          ? _value.open
          : open // ignore: cast_nullable_to_non_nullable
              as double?,
      high: freezed == high
          ? _value.high
          : high // ignore: cast_nullable_to_non_nullable
              as double?,
      low: freezed == low
          ? _value.low
          : low // ignore: cast_nullable_to_non_nullable
              as double?,
      close: null == close
          ? _value.close
          : close // ignore: cast_nullable_to_non_nullable
              as double,
      volume: freezed == volume
          ? _value.volume
          : volume // ignore: cast_nullable_to_non_nullable
              as int?,
      sma50: freezed == sma50
          ? _value.sma50
          : sma50 // ignore: cast_nullable_to_non_nullable
              as double?,
      sma200: freezed == sma200
          ? _value.sma200
          : sma200 // ignore: cast_nullable_to_non_nullable
              as double?,
      rsi14: freezed == rsi14
          ? _value.rsi14
          : rsi14 // ignore: cast_nullable_to_non_nullable
              as double?,
    ));
  }
}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _$PricePointImpl extends _PricePoint {
  const _$PricePointImpl(
      {this.id,
      required this.sector,
      required this.region,
      required this.tradeDate,
      required this.ticker,
      this.open,
      this.high,
      this.low,
      required this.close,
      this.volume,
      @JsonKey(name: 'sma_50') this.sma50,
      @JsonKey(name: 'sma_200') this.sma200,
      @JsonKey(name: 'rsi_14') this.rsi14})
      : super._();

  factory _$PricePointImpl.fromJson(Map<String, dynamic> json) =>
      _$$PricePointImplFromJson(json);

  @override
  final int? id;
  @override
  final String sector;
  @override
  final String region;
  @override
  final DateTime tradeDate;
  @override
  final String ticker;
  @override
  final double? open;
  @override
  final double? high;
  @override
  final double? low;
  @override
  final double close;
  @override
  final int? volume;
  @override
  @JsonKey(name: 'sma_50')
  final double? sma50;
  @override
  @JsonKey(name: 'sma_200')
  final double? sma200;
  @override
  @JsonKey(name: 'rsi_14')
  final double? rsi14;

  @override
  String toString() {
    return 'PricePoint(id: $id, sector: $sector, region: $region, tradeDate: $tradeDate, ticker: $ticker, open: $open, high: $high, low: $low, close: $close, volume: $volume, sma50: $sma50, sma200: $sma200, rsi14: $rsi14)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$PricePointImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.sector, sector) || other.sector == sector) &&
            (identical(other.region, region) || other.region == region) &&
            (identical(other.tradeDate, tradeDate) ||
                other.tradeDate == tradeDate) &&
            (identical(other.ticker, ticker) || other.ticker == ticker) &&
            (identical(other.open, open) || other.open == open) &&
            (identical(other.high, high) || other.high == high) &&
            (identical(other.low, low) || other.low == low) &&
            (identical(other.close, close) || other.close == close) &&
            (identical(other.volume, volume) || other.volume == volume) &&
            (identical(other.sma50, sma50) || other.sma50 == sma50) &&
            (identical(other.sma200, sma200) || other.sma200 == sma200) &&
            (identical(other.rsi14, rsi14) || other.rsi14 == rsi14));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, sector, region, tradeDate,
      ticker, open, high, low, close, volume, sma50, sma200, rsi14);

  /// Create a copy of PricePoint
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$PricePointImplCopyWith<_$PricePointImpl> get copyWith =>
      __$$PricePointImplCopyWithImpl<_$PricePointImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$PricePointImplToJson(
      this,
    );
  }
}

abstract class _PricePoint extends PricePoint {
  const factory _PricePoint(
      {final int? id,
      required final String sector,
      required final String region,
      required final DateTime tradeDate,
      required final String ticker,
      final double? open,
      final double? high,
      final double? low,
      required final double close,
      final int? volume,
      @JsonKey(name: 'sma_50') final double? sma50,
      @JsonKey(name: 'sma_200') final double? sma200,
      @JsonKey(name: 'rsi_14') final double? rsi14}) = _$PricePointImpl;
  const _PricePoint._() : super._();

  factory _PricePoint.fromJson(Map<String, dynamic> json) =
      _$PricePointImpl.fromJson;

  @override
  int? get id;
  @override
  String get sector;
  @override
  String get region;
  @override
  DateTime get tradeDate;
  @override
  String get ticker;
  @override
  double? get open;
  @override
  double? get high;
  @override
  double? get low;
  @override
  double get close;
  @override
  int? get volume;
  @override
  @JsonKey(name: 'sma_50')
  double? get sma50;
  @override
  @JsonKey(name: 'sma_200')
  double? get sma200;
  @override
  @JsonKey(name: 'rsi_14')
  double? get rsi14;

  /// Create a copy of PricePoint
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$PricePointImplCopyWith<_$PricePointImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
