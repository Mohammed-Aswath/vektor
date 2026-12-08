// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'news_article.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$NewsArticleImpl _$$NewsArticleImplFromJson(Map<String, dynamic> json) =>
    _$NewsArticleImpl(
      id: (json['id'] as num?)?.toInt(),
      sector: json['sector'] as String,
      region: json['region'] as String,
      publishedDate: DateTime.parse(json['published_date'] as String),
      sourceName: json['source_name'] as String,
      title: json['title'] as String,
      url: json['url'] as String,
      sentiment: (json['sentiment'] as num?)?.toDouble(),
      summarySnippet: json['summary_snippet'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$$NewsArticleImplToJson(_$NewsArticleImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sector': instance.sector,
      'region': instance.region,
      'published_date': instance.publishedDate.toIso8601String(),
      'source_name': instance.sourceName,
      'title': instance.title,
      'url': instance.url,
      'sentiment': instance.sentiment,
      'summary_snippet': instance.summarySnippet,
      'created_at': instance.createdAt?.toIso8601String(),
    };
