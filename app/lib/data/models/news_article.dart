import 'package:freezed_annotation/freezed_annotation.dart';

part 'news_article.freezed.dart';
part 'news_article.g.dart';

@freezed
class NewsArticle with _$NewsArticle {
  const NewsArticle._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory NewsArticle({
    int? id,
    required String sector,
    required String region,
    required DateTime publishedDate,
    required String sourceName,
    required String title,
    required String url,
    double? sentiment,
    String? summarySnippet,
    DateTime? createdAt,
  }) = _NewsArticle;

  factory NewsArticle.fromJson(Map<String, dynamic> json) => _$NewsArticleFromJson(json);

  // Helper aliases
  String get headline => title;
  String get source => sourceName;
  DateTime get publishedAt => publishedDate;
  double? get sentimentScore => sentiment;
  String? get summary => summarySnippet;
}
