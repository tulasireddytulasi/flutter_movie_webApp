@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor.dart';

@JS('window.open')
external JSFunction get _windowOpen;

@JS('window.open')
external set _windowOpen(JSFunction value);

void main() {
  testWidgets('editor links open a new isolated tab on click', (tester) async {
    final original = _windowOpen;
    addTearDown(() => _windowOpen = original);
    String? openedUrl;
    String? target;
    String? features;
    var openCount = 0;
    _windowOpen = (JSString url, JSString tab, JSString options) {
      openCount++;
      openedUrl = url.toDart;
      target = tab.toDart;
      features = options.toDart;
    }.toJS;

    await tester.pumpWidget(const MaterialApp(home: MdEditor()));
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      '[link text](https://google.com)',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('link text'));

    expect(openedUrl, 'https://google.com');
    expect(target, '_blank');
    expect(features, 'noopener,noreferrer');
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      '[unsafe](javascript:alert)',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('unsafe'));
    await tester.pumpAndSettle();
    expect(openCount, 1);
    expect(
      find.text('Only valid HTTP and HTTPS links can be opened.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
