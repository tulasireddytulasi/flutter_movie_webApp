import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:moviewebapp/app/core/config/r2_config.dart';

class PublicBlog {
  const PublicBlog({
    required this.id,
    required this.slug,
    required this.title,
    required this.category,
    required this.coverUrl,
    required this.summary,
    required this.authorName,
    required this.readingTimeMinutes,
    required this.publishedAt,
    required this.contentFileKey,
    required this.revision,
  });

  factory PublicBlog.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final slug = json['slug'];
    final title = json['title'];
    final category = json['category'];
    final coverUrl = json['coverUrl'];
    final summary = json['summary'];
    final authorName = json['authorName'];
    final minutes = json['readingTimeMinutes'];
    final publishedAt = json['publishedAt'];
    final key = json['contentFileKey'];
    final revision = json['revision'];
    final idPattern = RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._-]{0,35}$');
    final slugPattern = RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._-]{0,239}$');
    if (id is! String ||
        !idPattern.hasMatch(id) ||
        slug is! String ||
        !slugPattern.hasMatch(slug) ||
        title is! String ||
        title.isEmpty ||
        category is! String ||
        coverUrl is! String ||
        summary is! String ||
        authorName is! String ||
        (minutes != null && (minutes is! int || minutes < 1)) ||
        publishedAt is! String ||
        DateTime.tryParse(publishedAt) == null ||
        revision is! int ||
        revision < 1 ||
        key is! String ||
        key != 'blog_files/$id/v$revision.json') {
      throw const PublicBlogException('Invalid blog metadata.');
    }
    return PublicBlog(
      id: id,
      slug: slug,
      title: title,
      category: category,
      coverUrl: coverUrl,
      summary: summary,
      authorName: authorName,
      readingTimeMinutes: minutes as int?,
      publishedAt: DateTime.parse(publishedAt),
      contentFileKey: key,
      revision: revision,
    );
  }

  final String id;
  final String slug;
  final String title;
  final String category;
  final String coverUrl;
  final String summary;
  final String authorName;
  final int? readingTimeMinutes;
  final DateTime publishedAt;
  final String contentFileKey;
  final int revision;
}

class PublicBlogPage {
  const PublicBlogPage({required this.posts, required this.nextCursor});

  final List<PublicBlog> posts;
  final String? nextCursor;
}

class PublicBlogArticle {
  const PublicBlogArticle({required this.post, required this.markdown});

  final PublicBlog post;
  final String markdown;
}

class PublicBlogException implements Exception {
  const PublicBlogException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PublicBlogNotFound extends PublicBlogException {
  const PublicBlogNotFound() : super('Blog not found.');
}

abstract interface class PublicBlogRepository {
  Future<PublicBlogPage> list({String? cursor});
  Future<PublicBlogArticle> read(String slug);
}

class HttpPublicBlogRepository implements PublicBlogRepository {
  HttpPublicBlogRepository({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  static const _maxBytes = 8 * 1024 * 1024;
  final http.Client _client;
  final bool _ownsClient;

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final response = await _client.send(http.Request('GET', uri));
    if (response.statusCode == 404) {
      await response.stream.drain<void>();
      throw const PublicBlogNotFound();
    }
    if (response.statusCode != 200) {
      await response.stream.drain<void>();
      throw PublicBlogException(
        'Could not load blog (${response.statusCode}).',
      );
    }
    if (response.contentLength != null && response.contentLength! > _maxBytes) {
      await response.stream.listen(null).cancel();
      throw const PublicBlogException('Blog response exceeds the 8 MiB limit.');
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      if (bytes.length + chunk.length > _maxBytes) {
        throw const PublicBlogException(
          'Blog response exceeds the 8 MiB limit.',
        );
      }
      bytes.add(chunk);
    }
    Object? result;
    try {
      result = jsonDecode(utf8.decode(bytes.takeBytes()));
    } on FormatException {
      throw const PublicBlogException('Invalid blog response.');
    }
    if (result is! Map<String, dynamic>) {
      throw const PublicBlogException('Invalid blog response.');
    }
    return result;
  }

  Uri _metadataUri(Map<String, String> query) => Uri.parse(
    '${R2Config.signerUrl}/public-blogs',
  ).replace(queryParameters: query.isEmpty ? null : query);

  @override
  Future<PublicBlogPage> list({String? cursor}) async {
    final data = await _getJson(
      _metadataUri(cursor == null ? {} : {'cursor': cursor}),
    );
    final posts = data['posts'];
    final next = data['nextCursor'];
    if (posts is! List || (next != null && next is! String)) {
      throw const PublicBlogException('Invalid blog list.');
    }
    return PublicBlogPage(
      posts: [
        for (final post in posts)
          if (post is Map<String, dynamic>)
            PublicBlog.fromJson(post)
          else
            throw const PublicBlogException('Invalid blog metadata.'),
      ],
      nextCursor: next as String?,
    );
  }

  @override
  Future<PublicBlogArticle> read(String slug) async {
    final data = await _getJson(_metadataUri({'slug': slug}));
    final rawPost = data['post'];
    if (rawPost is! Map<String, dynamic>) {
      throw const PublicBlogException('Invalid blog metadata.');
    }
    final post = PublicBlog.fromJson(rawPost);
    if (post.slug != slug) {
      throw const PublicBlogException('Blog metadata does not match the URL.');
    }
    final document = await _getJson(
      Uri.parse('${R2Config.publicBaseUrl}/${post.contentFileKey}'),
    );
    final markdown = document['markdown'];
    if (document['schemaVersion'] != 1 ||
        document['postId'] != post.id ||
        document['revision'] != post.revision ||
        markdown is! String) {
      throw const PublicBlogException('Invalid published blog document.');
    }
    return PublicBlogArticle(post: post, markdown: markdown);
  }
}
