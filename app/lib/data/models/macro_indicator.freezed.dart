// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'macro_indicator.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

MacroIndicator _$MacroIndicatorFromJson(Map<String, dynamic> json) {
  return _MacroIndicator.fromJson(json);
}

/// @nodoc
mixin _$MacroIndicator {
  int? get id => throw _privateConstructorUsedError;
  String get indicatorCode => throw _privateConstructorUsedError;
  DateTime get observationDate => throw _privateConstructorUsedError;
  double get value => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;

  /// Serializes this MacroIndicator to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MacroIndicator
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MacroIndicatorCopyWith<MacroIndicator> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MacroIndicatorCopyWith<$Res> {
  factory $MacroIndicatorCopyWith(
          MacroIndicator value, $Res Function(MacroIndicator) then) =
      _$MacroIndicatorCopyWithImpl<$Res, MacroIndicator>;
  @useResult
  $Res call(
      {int? id,
      String indicatorCode,
      DateTime observationDate,
      double value,
      DateTime? createdAt});
}

/// @nodoc
class _$MacroIndicatorCopyWithImpl<$Res, $Val extends MacroIndicator>
    implements $MacroIndicatorCopyWith<$Res> {
  _$MacroIndicatorCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MacroIndicator
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? indicatorCode = null,
    Object? observationDate = null,
    Object? value = null,
    Object? createdAt = freezed,
  }) {
    return _then(_value.copyWith(
      id: freezed == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int?,
      indicatorCode: null == indicatorCode
          ? _value.indicatorCode
          : indicatorCode // ignore: cast_nullable_to_non_nullable
              as String,
      observationDate: null == observationDate
          ? _value.observationDate
          : observationDate // ignore: cast_nullable_to_non_nullable
              as DateTime,
      value: null == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as double,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MacroIndicatorImplCopyWith<$Res>
    implements $MacroIndicatorCopyWith<$Res> {
  factory _$$MacroIndicatorImplCopyWith(_$MacroIndicatorImpl value,
          $Res Function(_$MacroIndicatorImpl) then) =
      __$$MacroIndicatorImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int? id,
      String indicatorCode,
      DateTime observationDate,
      double value,
      DateTime? createdAt});
}

/// @nodoc
class __$$MacroIndicatorImplCopyWithImpl<$Res>
    extends _$MacroIndicatorCopyWithImpl<$Res, _$MacroIndicatorImpl>
    implements _$$MacroIndicatorImplCopyWith<$Res> {
  __$$MacroIndicatorImplCopyWithImpl(
      _$MacroIndicatorImpl _value, $Res Function(_$MacroIndicatorImpl) _then)
      : super(_value, _then);

  /// Create a copy of MacroIndicator
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? indicatorCode = null,
    Object? observationDate = null,
    Object? value = null,
    Object? createdAt = freezed,
  }) {
    return _then(_$MacroIndicatorImpl(
      id: freezed == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as int?,
      indicatorCode: null == indicatorCode
          ? _value.indicatorCode
          : indicatorCode // ignore: cast_nullable_to_non_nullable
              as String,
      observationDate: null == observationDate
          ? _value.observationDate
          : observationDate // ignore: cast_nullable_to_non_nullable
              as DateTime,
      value: null == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as double,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _$MacroIndicatorImpl extends _MacroIndicator {
  const _$MacroIndicatorImpl(
      {this.id,
      required this.indicatorCode,
      required this.observationDate,
      required this.value,
      this.createdAt})
      : super._();

  factory _$MacroIndicatorImpl.fromJson(Map<String, dynamic> json) =>
      _$$MacroIndicatorImplFromJson(json);

  @override
  final int? id;
  @override
  final String indicatorCode;
  @override
  final DateTime observationDate;
  @override
  final double value;
  @override
  final DateTime? createdAt;

  @override
  String toString() {
    return 'MacroIndicator(id: $id, indicatorCode: $indicatorCode, observationDate: $observationDate, value: $value, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MacroIndicatorImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.indicatorCode, indicatorCode) ||
                other.indicatorCode == indicatorCode) &&
            (identical(other.observationDate, observationDate) ||
                other.observationDate == observationDate) &&
            (identical(other.value, value) || other.value == value) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType, id, indicatorCode, observationDate, value, createdAt);

  /// Create a copy of MacroIndicator
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MacroIndicatorImplCopyWith<_$MacroIndicatorImpl> get copyWith =>
      __$$MacroIndicatorImplCopyWithImpl<_$MacroIndicatorImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MacroIndicatorImplToJson(
      this,
    );
  }
}

abstract class _MacroIndicator extends MacroIndicator {
  const factory _MacroIndicator(
      {final int? id,
      required final String indicatorCode,
      required final DateTime observationDate,
      required final double value,
      final DateTime? createdAt}) = _$MacroIndicatorImpl;
  const _MacroIndicator._() : super._();

  factory _MacroIndicator.fromJson(Map<String, dynamic> json) =
      _$MacroIndicatorImpl.fromJson;

  @override
  int? get id;
  @override
  String get indicatorCode;
  @override
  DateTime get observationDate;
  @override
  double get value;
  @override
  DateTime? get createdAt;

  /// Create a copy of MacroIndicator
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MacroIndicatorImplCopyWith<_$MacroIndicatorImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
