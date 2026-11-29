import 'dart:typed_data';

void downloadImage(Uint8List bytes, String fileName) =>
    throw UnsupportedError('Browser downloads require web');

bool get supportsBrowserShare => false;

String get currentPageUrl => Uri.base.toString();

void openShareTab(Uri uri) =>
    throw UnsupportedError('Browser tabs require web');
