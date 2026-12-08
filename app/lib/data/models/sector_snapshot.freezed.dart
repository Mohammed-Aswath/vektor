// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sector_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

SectorSnapshot _$SectorSnapshotFromJson(Map<String, dynamic> json) {
  return _SectorSnapshot.fromJson(json);
}

/// @nodoc
mixin _$SectorSnapshot {
  int? get id => throw _privateConstructorUsedError;
  String get sector => throw _privateConstructorUsedError;
  String get region => throw _privateConstructorUsedError;
  DateTime get snapshotDate => throw _privateConstructorUsedError;
  String get benchmarkTicker => throw _privateConstructorUsedError;
  double? get priceClose => throw _privateConstructorUsedError;
  double? get priceChangePct => throw _privateConstructorUsedError;
  int? get volume => throw _privateConstructorUsedError;
  @JsonKey(name: 'volume_sma20')
  int? get volumeSma20 => throw _privateConstructorUsedError;
  @JsonKey(name: 'sma_50')
  double? get sma50 => throw _privateConstructorUsedError;
  @JsonKey(name: 'sma_200')
  double? get sma200 => throw _privateConstructorUsedError;
  @JsonKey(name: 'rsi_14')
  double? get rsi14 => throw _privateConstructorUsedError;
  double? get peRatio => throw _privateConstructorUsedError;
  double? get marketCapB => throw _privateConstructorUsedError;
  Map<String, dynamic> get sectorSpecificJson =>
      throw _privateConstructorUsedError;
  double? get newsSentiment => throw _privateConstructorUsedError;
  int get newsArticleCount => throw _privateConstructorUsedError;
  double? get scoreFundamental => throw _privateConstructorUsedError;
  double? get scoreTechnical => throw _privateConstructorUsedError;
  double? get scoreMacroSentiment => throw _privateConstructorUsedError;
  double? get scoreTotal => throw _privateConstructorUsedError;
  String? get hypeState => throw _privateConstructorUsedError;
  double? get substanceScore => throw _privateConstructorUsedError;
  String? get llmSummary => throw _privateConstructorUsedError;
  String? get llmHypeRationale => throw _privateConstructorUsedError;
  String? get llmProvider => throw _privateConstructorUsedError;
  String? get pipelineRunId => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;

  /// Serializes this SectorSnapshot to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of SectorSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SectorSnapshotCopyWith<SectorSnapshot> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SectorSnapshotCopyWith<$Res> {
  factory $SectorSnapshotCopyWith(
          SectorSnapshot value, $Res Function(SectorSnapshot) then) =
      _$SectorSnapshotCopyWithImpl<$Res, SectorSnapshot>;
  @useResult
  $Res call(
      {int? id,
      String sector,
      String region,
      DateTime snapshotDate,
      String benchmarkTicker,
      double? priceClose,
      double? priceChangePct,
      int? volume,
      @JsonKey(name: 'volume_sma20') int? volumeSma20,
      @JsonKey(name: 'sma_50') double? sma50,
      @JsonKey(name: 'sma_200') double? sma200,
      @JsonKey(name: 'rsi_14') double? rsi14,
      double? peRatio,
      double? marketCapB,
      Map<String, dynamic> sectorSpecificJson,
      double? newsSentiment,
      int newsArticleCount,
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
      DateTime? createdAt});
}

/// @nodoc
class _$SectorSnapshotCopyWithImpl<$Res, $Val extends SectorSnapshot>
    implements $SectorSnapshotCopyWith<$Res> {
  _$SectorSnapshotCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SectorSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? sector = null,
    Object? region = null,
    Object? snapshotDate = null,
    Object? benchmarkTicker = null,
    Object? priceClose = freezed,
    Object? priceChangePct = freezed,
    Object? volume = freezed,
    Object? volumeSma20 = freezed,
    Object? sma50 = freezed,
    Object? sma200 = freezed,
    Object? rsi14 = freezed,
    Object? peRatio = freezed,
    Object? marketCapB = freezed,
    Object? sectorSpecificJson = null,
    Object? newsSentiment = freezed,
    Object? newsArticleCount = null,
    Object? scoreFundamental = freezed,
    Object? scoreTechnical = freezed,
    Object? scoreMacroSentiment = freezed,
    Object? scoreTotal = freezed,
    Object? hypeState = freezed,
    Object? substanceScore = freezed,
    Object? llmSummary = freezed,
    Object? llmHypeRationale = freezed,
    Object? llmProvider = freezed,
    Object? pipelineRunId = freezed,
    Object? createdAt = freezed,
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
      snapshotDate: null == snapshotDate
          ? _value.snapshotDate
          : snapshotDate // ignore: cast_nullable_to_non_nullable
              as DateTime,
      benchmarkTicker: null == benchmarkTicker
          ? _value.benchmarkTicker
          : benchmarkTicker // ignore: cast_nullable_to_non_nullable
              as String,
      priceClose: freezed == priceClose
          ? _value.priceClose
          : priceClose // ignore: cast_nullable_to_non_nullable
              as double?,
      priceChangePct: freezed == priceChangePct
          ? _value.priceChangePct
          : priceChangePct // ignore: cast_nullable_to_non_nullable
              as double?,
      volume: freezed == volume
          ? _value.volume
          : volume // ignore: cast_nullable_to_non_nullable
              as int?,
      volumeSma20: freezed == volumeSma20
          ? _value.volumeSma20
          : volumeSma20 // ignore: cast_nullable_to_non_nullable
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
      peRatio: freezed == peRatio
          ? _value.peRatio
          : peRatio // ignore: cast_nullable_to_non_nullable
              as double?,
      marketCapB: freezed == marketCapB
          ? _value.marketCapB
          : marketCapB // ignore: cast_nullable_to_non_nullable
              as double?,
      sectorSpecificJson: null == sectorSpecificJson
          ? _value.sectorSpecificJson
          : sectorSpecificJson // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
      newsSentiment: freezed == newsSentiment
          ? _value.newsSentiment
          : newsSentiment // ignore: cast_nullable_to_non_nullable
              as double?,
      newsArticleCount: null == newsArticleCount
          ? _value.newsArticleCount
          : newsArticleCount // ignore: cast_nullable_to_non_nullable
              as int,
      scoreFundamental: freezed == scoreFundamental
          ? _value.scoreFundamental
          : scoreFundamental // ignore: cast_nullable_to_non_nullable
              as double?,
      scoreTechnical: freezed == scoreTechnical
          ? _value.scoreTechnical
          : scoreTechnical // ignore: cast_nullable_to_non_nullable
              as double?,
      scoreMacroSentiment: freezed == scoreMacroSentiment
          ? _value.scoreMacroSentiment
          : scoreMacroSentiment // ignore: cast_nullable_to_non_nullable
              as double?,
      scoreTotal: freezed == scoreTotal
          ? _value.scoreTotal
          : scoreTotal // ignore: cast_nullable_to_non_nullable
              as double?,
      hypeState: freezed == hypeState
          ? _value.hypeState
          : hypeState // ignore: cast_nullable_to_non_nullable
              as String?,
      substanceScore: freezed == substanceScore
          ? _value.substanceScore
          : substanceScore // ignore: cast_nullable_to_non_nullable
              as double?,
      llmSummary: freezed == llmSummary
          ? _value.llmSummary
          : llmSummary // ignore: cast_nullable_to_non_nullable
              as String?,
      llmHypeRationale: freezed == llmHypeRationale
          ? _value.llmHypeRationale
          : llmHypeRationale // ignore: cast_nullable_to_non_nullable
              as String?,
      llmProvider: freezed == llmProvider
          ? _value.llmProvider
          : llmProvider // ignore: cast_nullable_to_non_nullable
              as String?,
      pipelineRunId: freezed == pipelineRunId
          ? _value.pipelineRunId
          : pipelineRunId // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$SectorSnapshotImplCopyWith<$Res>
    implements $SectorSnapshotCopyWith<$Res> {
  factory _$$SectorSnapshotImplCopyWith(_$SectorSnapshotImpl value,
          $Res Function(_$SectorSnapshotImpl) then) =
      __$$SectorSnapshotImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int? id,
      String sector,
      String region,
      DateTime snapshotDate,
      String benchmarkTicker,
      double? priceClose,
      double? priceChangePct,
      int? volume,
      @JsonKey(name: 'volume_sma20') int? volumeSma20,
      @JsonKey(name: 'sma_50') double? sma50,
      @JsonKey(name: 'sma_200') double? sma200,
      @JsonKey(name: 'rsi_14') double? rsi14,
      double? peRatio,
      double? marketCapB,
      Map<String, dynamic> sectorSpecificJson,
      double? newsSentiment,
      int newsArticleCount,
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
      DateTime? createdAt});
}

/// @nodoc
class __$$SectorSnapshotImplCopyWithImpl<$Res>
    extends _$SectorSnapshotCopyWithImpl<$Res, _$SectorSnapshotImpl>
    implements _$$SectorSnapshotImplCopyWith<$Res> {
  __$$SectorSnapshotImplCopyWithImpl(
      _$SectorSnapshotImpl _value, $Res Function(_$SectorSnapshotImpl) _then)
      : super(_value, _then);

  /// Create a copy of SectorSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? sector = null,
    Object? region = null,
    Object? snapshotDate = null,
    Object? benchmarkTicker = null,
    Object? priceClose = freezed,
    Object? priceChangePct = freezed,
    Object? volume = freezed,
    Object? volumeSma20 = freezed,
    Object? sma50 = freezed,
    Object? sma200 = freezed,
    Object? rsi14 = freezed,
    Object? peRatio = freezed,
    Object? marketCapB = freezed,
    Object? sectorSpecificJson = null,
    Object? newsSentiment = freezed,
    Object? newsArticleCount = null,
    Object? scoreFundamental = freezed,
    Object? scoreTechnical = freezed,
    Object? scoreMacroSentiment = freezed,
    Object? scoreTotal = freezed,
    Object? hypeState = freezed,
    Object? substanceScore = freezed,
    Object? llmSummary = freezed,
    Object? llmHypeRationale = freezed,
    Object? llmProvider = freezed,
    Object? pipelineRunId = freezed,
    Object? createdAt = freezed,
  }) {
    return _then(_$SectorSnapshotImpl(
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
      snapshotDate: null == snapshotDate
          ? _value.snapshotDate
          : snapshotDate // ignore: cast_nullable_to_non_nullable
              as DateTime,
      benchmarkTicker: null == benchmarkTicker
          ? _value.benchmarkTicker
          : benchmarkTicker // ignore: cast_nullable_to_non_nullable
              as String,
      priceClose: freezed == priceClose
          ? _value.priceClose
          : priceClose // ignore: cast_nullable_to_non_nullable
              as double?,
      priceChangePct: freezed == priceChangePct
          ? _value.priceChangePct
          : priceChangePct // ignore: cast_nullable_to_non_nullable
              as double?,
      volume: freezed == volume
          ? _value.volume
          : volume // ignore: cast_nullable_to_non_nullable
              as int?,
      volumeSma20: freezed == volumeSma20
          ? _value.volumeSma20
          : volumeSma20 // ignore: cast_nullable_to_non_nullable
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
      peRatio: freezed == peRatio
          ? _value.peRatio
          : peRatio // ignore: cast_nullable_to_non_nullable
              as double?,
      marketCapB: freezed == marketCapB
          ? _value.marketCapB
          : marketCapB // ignore: cast_nullable_to_non_nullable
              as double?,
      sectorSpecificJson: null == sectorSpecificJson
          ? _value._sectorSpecificJson
          : sectorSpecificJson // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
      newsSentiment: freezed == newsSentiment
          ? _value.newsSentiment
          : newsSentiment // ignore: cast_nullable_to_non_nullable
              as double?,
      newsArticleCount: null == newsArticleCount
          ? _value.newsArticleCount
          : newsArticleCount // ignore: cast_nullable_to_non_nullable
              as int,
      scoreFundamental: freezed == scoreFundamental
          ? _value.scoreFundamental
          : scoreFundamental // ignore: cast_nullable_to_non_nullable
              as double?,
      scoreTechnical: freezed == scoreTechnical
          ? _value.scoreTechnical
          : scoreTechnical // ignore: cast_nullable_to_non_nullable
              as double?,
      scoreMacroSentiment: freezed == scoreMacroSentiment
          ? _value.scoreMacroSentiment
          : scoreMacroSentiment // ignore: cast_nullable_to_non_nullable
              as double?,
      scoreTotal: freezed == scoreTotal
          ? _value.scoreTotal
          : scoreTotal // ignore: cast_nullable_to_non_nullable
              as double?,
      hypeState: freezed == hypeState
          ? _value.hypeState
          : hypeState // ignore: cast_nullable_to_non_nullable
              as String?,
      substanceScore: freezed == substanceScore
          ? _value.substanceScore
          : substanceScore // ignore: cast_nullable_to_non_nullable
              as double?,
      llmSummary: freezed == llmSummary
          ? _value.llmSummary
          : llmSummary // ignore: cast_nullable_to_non_nullable
              as String?,
      llmHypeRationale: freezed == llmHypeRationale
          ? _value.llmHypeRationale
          : llmHypeRationale // ignore: cast_nullable_to_non_nullable
              as String?,
      llmProvider: freezed == llmProvider
          ? _value.llmProvider
          : llmProvider // ignore: cast_nullable_to_non_nullable
              as String?,
      pipelineRunId: freezed == pipelineRunId
          ? _value.pipelineRunId
          : pipelineRunId // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _$SectorSnapshotImpl extends _SectorSnapshot {
  const _$SectorSnapshotImpl(
      {this.id,
      required this.sector,
      required this.region,
      required this.snapshotDate,
      required this.benchmarkTicker,
      this.priceClose,
      this.priceChangePct,
      this.volume,
      @JsonKey(name: 'volume_sma20') this.volumeSma20,
      @JsonKey(name: 'sma_50') this.sma50,
      @JsonKey(name: 'sma_200') this.sma200,
      @JsonKey(name: 'rsi_14') this.rsi14,
      this.peRatio,
      this.marketCapB,
      final Map<String, dynamic> sectorSpecificJson = const {},
      this.newsSentiment,
      this.newsArticleCount = 0,
      this.scoreFundamental,
      this.scoreTechnical,
      this.scoreMacroSentiment,
      this.scoreTotal,
      this.hypeState,
      this.substanceScore,
      this.llmSummary,
      this.llmHypeRationale,
      this.llmProvider,
      this.pipelineRunId,
      this.createdAt})
      : _sectorSpecificJson = sectorSpecificJson,
        super._();

  factory _$SectorSnapshotImpl.fromJson(Map<String, dynamic> json) =>
      _$$SectorSnapshotImplFromJson(json);

  @override
  final int? id;
  @override
  final String sector;
  @override
  final String region;
  @override
  final DateTime snapshotDate;
  @override
  final String benchmarkTicker;
  @override
  final double? priceClose;
  @override
  final double? priceChangePct;
  @override
  final int? volume;
  @override
  @JsonKey(name: 'volume_sma20')
  final int? volumeSma20;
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
  final double? peRatio;
  @override
  final double? marketCapB;
  final Map<String, dynamic> _sectorSpecificJson;
  @override
  @JsonKey()
  Map<String, dynamic> get sectorSpecificJson {
    if (_sectorSpecificJson is EqualUnmodifiableMapView)
      return _sectorSpecificJson;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_sectorSpecificJson);
  }

  @override
  final double? newsSentiment;
  @override
  @JsonKey()
  final int newsArticleCount;
  @override
  final double? scoreFundamental;
  @override
  final double? scoreTechnical;
  @override
  final double? scoreMacroSentiment;
  @override
  final double? scoreTotal;
  @override
  final String? hypeState;
  @override
  final double? substanceScore;
  @override
  final String? llmSummary;
  @override
  final String? llmHypeRationale;
  @override
  final String? llmProvider;
  @override
  final String? pipelineRunId;
  @override
  final DateTime? createdAt;

  @override
  String toString() {
    return 'SectorSnapshot(id: $id, sector: $sector, region: $region, snapshotDate: $snapshotDate, benchmarkTicker: $benchmarkTicker, priceClose: $priceClose, priceChangePct: $priceChangePct, volume: $volume, volumeSma20: $volumeSma20, sma50: $sma50, sma200: $sma200, rsi14: $rsi14, peRatio: $peRatio, marketCapB: $marketCapB, sectorSpecificJson: $sectorSpecificJson, newsSentiment: $newsSentiment, newsArticleCount: $newsArticleCount, scoreFundamental: $scoreFundamental, scoreTechnical: $scoreTechnical, scoreMacroSentiment: $scoreMacroSentiment, scoreTotal: $scoreTotal, hypeState: $hypeState, substanceScore: $substanceScore, llmSummary: $llmSummary, llmHypeRationale: $llmHypeRationale, llmProvider: $llmProvider, pipelineRunId: $pipelineRunId, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SectorSnapshotImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.sector, sector) || other.sector == sector) &&
            (identical(other.region, region) || other.region == region) &&
            (identical(other.snapshotDate, snapshotDate) ||
                other.snapshotDate == snapshotDate) &&
            (identical(other.benchmarkTicker, benchmarkTicker) ||
                other.benchmarkTicker == benchmarkTicker) &&
            (identical(other.priceClose, priceClose) ||
                other.priceClose == priceClose) &&
            (identical(other.priceChangePct, priceChangePct) ||
                other.priceChangePct == priceChangePct) &&
            (identical(other.volume, volume) || other.volume == volume) &&
            (identical(other.volumeSma20, volumeSma20) ||
                other.volumeSma20 == volumeSma20) &&
            (identical(other.sma50, sma50) || other.sma50 == sma50) &&
            (identical(other.sma200, sma200) || other.sma200 == sma200) &&
            (identical(other.rsi14, rsi14) || other.rsi14 == rsi14) &&
            (identical(other.peRatio, peRatio) || other.peRatio == peRatio) &&
            (identical(other.marketCapB, marketCapB) ||
                other.marketCapB == marketCapB) &&
            const DeepCollectionEquality()
                .equals(other._sectorSpecificJson, _sectorSpecificJson) &&
            (identical(other.newsSentiment, newsSentiment) ||
                other.newsSentiment == newsSentiment) &&
            (identical(other.newsArticleCount, newsArticleCount) ||
                other.newsArticleCount == newsArticleCount) &&
            (identical(other.scoreFundamental, scoreFundamental) ||
                other.scoreFundamental == scoreFundamental) &&
            (identical(other.scoreTechnical, scoreTechnical) ||
                other.scoreTechnical == scoreTechnical) &&
            (identical(other.scoreMacroSentiment, scoreMacroSentiment) ||
                other.scoreMacroSentiment == scoreMacroSentiment) &&
            (identical(other.scoreTotal, scoreTotal) ||
                other.scoreTotal == scoreTotal) &&
            (identical(other.hypeState, hypeState) ||
                other.hypeState == hypeState) &&
            (identical(other.substanceScore, substanceScore) ||
                other.substanceScore == substanceScore) &&
            (identical(other.llmSummary, llmSummary) ||
                other.llmSummary == llmSummary) &&
            (identical(other.llmHypeRationale, llmHypeRationale) ||
                other.llmHypeRationale == llmHypeRationale) &&
            (identical(other.llmProvider, llmProvider) ||
                other.llmProvider == llmProvider) &&
            (identical(other.pipelineRunId, pipelineRunId) ||
                other.pipelineRunId == pipelineRunId) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        id,
        sector,
        region,
        snapshotDate,
        benchmarkTicker,
        priceClose,
        priceChangePct,
        volume,
        volumeSma20,
        sma50,
        sma200,
        rsi14,
        peRatio,
        marketCapB,
        const DeepCollectionEquality().hash(_sectorSpecificJson),
        newsSentiment,
        newsArticleCount,
        scoreFundamental,
        scoreTechnical,
        scoreMacroSentiment,
        scoreTotal,
        hypeState,
        substanceScore,
        llmSummary,
        llmHypeRationale,
        llmProvider,
        pipelineRunId,
        createdAt
      ]);

  /// Create a copy of SectorSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SectorSnapshotImplCopyWith<_$SectorSnapshotImpl> get copyWith =>
      __$$SectorSnapshotImplCopyWithImpl<_$SectorSnapshotImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SectorSnapshotImplToJson(
      this,
    );
  }
}

abstract class _SectorSnapshot extends SectorSnapshot {
  const factory _SectorSnapshot(
      {final int? id,
      required final String sector,
      required final String region,
      required final DateTime snapshotDate,
      required final String benchmarkTicker,
      final double? priceClose,
      final double? priceChangePct,
      final int? volume,
      @JsonKey(name: 'volume_sma20') final int? volumeSma20,
      @JsonKey(name: 'sma_50') final double? sma50,
      @JsonKey(name: 'sma_200') final double? sma200,
      @JsonKey(name: 'rsi_14') final double? rsi14,
      final double? peRatio,
      final double? marketCapB,
      final Map<String, dynamic> sectorSpecificJson,
      final double? newsSentiment,
      final int newsArticleCount,
      final double? scoreFundamental,
      final double? scoreTechnical,
      final double? scoreMacroSentiment,
      final double? scoreTotal,
      final String? hypeState,
      final double? substanceScore,
      final String? llmSummary,
      final String? llmHypeRationale,
      final String? llmProvider,
      final String? pipelineRunId,
      final DateTime? createdAt}) = _$SectorSnapshotImpl;
  const _SectorSnapshot._() : super._();

  factory _SectorSnapshot.fromJson(Map<String, dynamic> json) =
      _$SectorSnapshotImpl.fromJson;

  @override
  int? get id;
  @override
  String get sector;
  @override
  String get region;
  @override
  DateTime get snapshotDate;
  @override
  String get benchmarkTicker;
  @override
  double? get priceClose;
  @override
  double? get priceChangePct;
  @override
  int? get volume;
  @override
  @JsonKey(name: 'volume_sma20')
  int? get volumeSma20;
  @override
  @JsonKey(name: 'sma_50')
  double? get sma50;
  @override
  @JsonKey(name: 'sma_200')
  double? get sma200;
  @override
  @JsonKey(name: 'rsi_14')
  double? get rsi14;
  @override
  double? get peRatio;
  @override
  double? get marketCapB;
  @override
  Map<String, dynamic> get sectorSpecificJson;
  @override
  double? get newsSentiment;
  @override
  int get newsArticleCount;
  @override
  double? get scoreFundamental;
  @override
  double? get scoreTechnical;
  @override
  double? get scoreMacroSentiment;
  @override
  double? get scoreTotal;
  @override
  String? get hypeState;
  @override
  double? get substanceScore;
  @override
  String? get llmSummary;
  @override
  String? get llmHypeRationale;
  @override
  String? get llmProvider;
  @override
  String? get pipelineRunId;
  @override
  DateTime? get createdAt;

  /// Create a copy of SectorSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SectorSnapshotImplCopyWith<_$SectorSnapshotImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
