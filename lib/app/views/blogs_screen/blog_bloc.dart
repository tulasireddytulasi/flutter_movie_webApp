import 'package:moviewebapp/app/views/blogs_screen/blog_json.dart';

class Blog {
  const Blog({
    required this.id,
    required this.title,
    required this.poster,
    required this.createDate,
    required this.readTime,
  });

  factory Blog.fromJson(Map<String, dynamic> json) => Blog(
    id: json['id'] as String,
    title: json['blogTitle'] as String,
    poster: json['blogPoster'] as String,
    createDate: json['blogCreateDate'] as String,
    readTime: json['blogReadTime'] as String,
  );

  final String id;
  final String title;
  final String poster;
  final String createDate;
  final String readTime;
}

typedef BlogLoader = Future<List<Map<String, dynamic>>> Function();

class BlogNetworkException implements Exception {
  const BlogNetworkException();
}

class BlogBloc {
  BlogBloc({BlogLoader? loader}) : _loader = loader ?? _loadLocalBlogs;

  final BlogLoader _loader;

  static Future<List<Map<String, dynamic>>> _loadLocalBlogs() async => blogJson;

  Future<List<Blog>> fetchBlogs() async {
    final data = await _loader();
    return List<Blog>.unmodifiable(data.map(Blog.fromJson));
  }
}
