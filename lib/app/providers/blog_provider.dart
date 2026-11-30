import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' show ClientException;
import 'package:moviewebapp/app/views/blogs_screen/blog_bloc.dart';

enum BlogStatus { initial, loading, success, empty, noNetwork, error }

class BlogProvider extends ChangeNotifier {
  BlogProvider({BlogBloc? bloc}) : _bloc = bloc ?? BlogBloc();

  final BlogBloc _bloc;
  BlogStatus _status = BlogStatus.initial;
  List<Blog> _blogs = const [];
  String? _message;
  bool _disposed = false;

  BlogStatus get status => _status;
  List<Blog> get blogs => _blogs;
  String? get message => _message;

  Future<void> fetchBlogs() async {
    if (_disposed || _status == BlogStatus.loading) return;
    _status = BlogStatus.loading;
    _message = null;
    notifyListeners();
    try {
      final blogs = await _bloc.fetchBlogs();
      if (_disposed) return;
      _blogs = blogs;
      _status = blogs.isEmpty ? BlogStatus.empty : BlogStatus.success;
    } on BlogNetworkException {
      _setNetworkError();
    } on ClientException {
      _setNetworkError();
    } on TimeoutException {
      _setNetworkError();
    } catch (_) {
      _status = BlogStatus.error;
      _message = 'Unable to load blogs. Please try again.';
    }
    if (!_disposed) notifyListeners();
  }

  void _setNetworkError() {
    _status = BlogStatus.noNetwork;
    _message =
        'Unable to connect. Check your internet connection and try again.';
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
