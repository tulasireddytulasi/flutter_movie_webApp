import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

bool get supportsBrowserShare => web.window.navigator
    .getProperty<JSAny?>('share'.toJS)
    .typeofEquals('function');

String get currentPageUrl => web.window.location.href;

void openShareTab(Uri uri) {
  web.window.open(uri.toString(), '_blank', 'noopener,noreferrer');
}
