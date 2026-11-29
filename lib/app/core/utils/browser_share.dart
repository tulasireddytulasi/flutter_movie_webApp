bool get supportsBrowserShare => false;

String get currentPageUrl => Uri.base.toString();

void openShareTab(Uri uri) =>
    throw UnsupportedError('Browser tabs require web');
