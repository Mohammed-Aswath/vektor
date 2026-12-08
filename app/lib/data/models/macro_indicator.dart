import 'package:freezed_annotation/freezed_annotation.dart';

part 'macro_indicator.freezed.dart';
part 'macro_indicator.g.dart';

@freezed
class MacroIndicator with _$MacroIndicator {
  const MacroIndicator._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory MacroIndicator({
    int? id,
    required String indicatorCode,
    required DateTime observationDate,
    required double value,
    DateTime? createdAt,
  }) = _MacroIndicator;

  factory MacroIndicator.fromJson(Map<String, dynamic> json) => _$MacroIndicatorFromJson(json);
}
