import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/theme/app_theme.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor.dart';
import 'package:moviewebapp/app/views/md_editor/md_blog_preview.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_preview.dart';

void main() {
  testWidgets('blog header updates live and its theme is independent', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: ThemeData.light(), home: const MdEditor()),
    );
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      'Article body',
    );
    await tester.tap(find.text('Blog Details'));
    await tester.pumpAndSettle();
    for (final (name, value) in [
      ('category', 'MCU'),
      ('title', 'Doomsday'),
      ('coverUrl', 'not-a-network-url'),
      ('summary', 'A movie summary'),
    ]) {
      final field = find.byKey(ValueKey('blog-details-$name'));
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pump();
    }

    final preview = find.byType(MdBlogPreview);
    expect(
      find.descendant(of: preview, matching: find.text('MCU')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: preview, matching: find.text('Doomsday')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: preview, matching: find.text('A movie summary')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: preview, matching: find.text('Sample metadata')),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Image unavailable: Doomsday',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('6 Min Read', findRichText: true), findsWidgets);

    await tester.tap(find.byTooltip('Use dark preview'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Use light preview'), findsOneWidget);
    final markdown = tester.element(find.byType(MarkdownPreview));
    expect(Theme.of(markdown).brightness, Brightness.dark);
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.light,
    );
    await tester.tap(find.text('Editor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Split'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Use light preview'), findsOneWidget);

    final titleField = find.byKey(const ValueKey('blog-details-title'));
    await tester.ensureVisible(titleField);
    await tester.enterText(titleField, 'Updated title');
    await tester.pump();
    expect(
      find.descendant(of: preview, matching: find.text('Updated title')),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Article body'),
      200,
      scrollable: find.descendant(
        of: preview,
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Article body'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long header content fits a narrow split preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));
    await tester.tap(find.text('Blog Details'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('blog-details-category')),
      'A very long category name',
    );
    await tester.pump();
    final cover = find.byKey(const ValueKey('blog-details-coverUrl'));
    await tester.ensureVisible(cover);
    await tester.enterText(cover, 'invalid');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'blog details survive collapse and view changes without changing the body',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: MdEditor()));
      final body = find.byKey(const ValueKey('markdown-text-input'));
      await tester.enterText(body, 'Article body');
      await tester.tap(find.text('Blog Details'));
      await tester.pumpAndSettle();

      for (final (name, value) in [
        ('category', 'MCU'),
        ('title', 'Doomsday'),
        ('coverUrl', 'https://example.com/cover.jpg'),
        ('summary', 'A movie summary'),
      ]) {
        final field = find.byKey(ValueKey('blog-details-$name'));
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
        await tester.pump();
      }

      await tester.tap(find.byTooltip('Hide sidebar'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('workspace-divider')),
        const Offset(50, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blog Details'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('blog-details-title')), findsNothing);
      expect(tester.widget<TextField>(body).controller!.text, 'Article body');

      await tester.tap(find.text('Preview'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Split'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blog Details'));
      await tester.pumpAndSettle();

      for (final (name, value) in [
        ('category', 'MCU'),
        ('title', 'Doomsday'),
        ('coverUrl', 'https://example.com/cover.jpg'),
        ('summary', 'A movie summary'),
      ]) {
        final field = find.byKey(ValueKey('blog-details-$name'));
        final editable = find.descendant(
          of: field,
          matching: find.byType(EditableText),
        );
        expect(tester.widget<EditableText>(editable).controller.text, value);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('expanded details remain usable in a narrow window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));
    await tester.tap(find.byTooltip('Editor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blog Details'));
    await tester.pumpAndSettle();
    final summary = find.byKey(const ValueKey('blog-details-summary'));
    await tester.ensureVisible(summary);
    await tester.enterText(summary, 'Summary');
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('markdown-text-input')), findsOneWidget);
  });

  testWidgets('toolbar formats text and restores input focus and selection', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));
    await tester.enterText(find.byType(TextField), 'hello');
    final field = tester.widget<TextField>(find.byType(TextField));
    field.controller!.selection = const TextSelection(
      baseOffset: 5,
      extentOffset: 0,
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Bold'));
    await tester.pumpAndSettle();
    expect(field.controller!.text, '**hello**');
    expect(
      field.controller!.selection,
      const TextSelection(baseOffset: 2, extentOffset: 7),
    );
    expect(field.focusNode!.hasFocus, isTrue);
    expect(find.text('hello'), findsWidgets);

    await tester.tap(find.byTooltip('Link'));
    await tester.pumpAndSettle();
    expect(field.controller!.text, '**[hello](https://example.com)**');
    expect(
      field.controller!.selection.textInside(field.controller!.text),
      'https://example.com',
    );
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.byTooltip('Headings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Heading 2'));
    await tester.pumpAndSettle();
    expect(field.controller!.text, '##Heading');
    expect(
      field.controller!.selection.textInside(field.controller!.text),
      'Heading',
    );
    expect(field.focusNode!.hasFocus, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'toolbar is disabled in preview and can scroll in a narrow window',
    (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: MdEditor()));
      await tester.tap(find.byTooltip('Preview'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.format_bold),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byTooltip('Editor'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Image'));
      await tester.tap(find.byTooltip('Image'));
      await tester.pumpAndSettle();
      final controller = tester
          .widget<TextField>(find.byType(TextField))
          .controller!;
      expect(controller.text, '![alt text](https://example.com/image.png)');
      expect(controller.selection.textInside(controller.text), 'alt text');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('sidebar and view modes change the visible frame', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));

    expect(find.text('File explorer coming soon'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(
      find.text('Your Markdown preview will appear here as you write.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Hide sidebar'));
    await tester.pump();
    expect(find.text('File explorer coming soon'), findsNothing);

    await tester.tap(find.text('Editor'));
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    expect(
      find.text('Your Markdown preview will appear here as you write.'),
      findsNothing,
    );

    await tester.tap(find.text('Preview'));
    await tester.pump();
    expect(find.byType(TextField), findsNothing);
    expect(
      find.text('Your Markdown preview will appear here as you write.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Split'));
    await tester.pump();
    await tester.tap(find.byTooltip('Show sidebar'));
    await tester.pump();
    expect(find.text('File explorer coming soon'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(
      find.text('Your Markdown preview will appear here as you write.'),
      findsOneWidget,
    );
  });

  testWidgets('divider resizes and keeps both panes visible', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));
    final divider = find.byKey(const ValueKey('workspace-divider'));
    final initialX = tester.getCenter(divider).dx;

    await tester.drag(divider, const Offset(100, 0));
    await tester.pump();
    expect(tester.getCenter(divider).dx, greaterThan(initialX));

    await tester.drag(divider, const Offset(2000, 0));
    await tester.pump();
    expect(
      find.text('Your Markdown preview will appear here as you write.'),
      findsOneWidget,
    );
    expect(tester.getSize(find.byType(MarkdownPreview)).width, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing updates status and survives layout and view changes', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));
    expect(find.text('Lines: 1    Words: 0    Ln 1, Col 1'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '#Hello\nTwo words');
    await tester.pump();
    expect(find.text('Lines: 2    Words: 3    Ln 2, Col 10'), findsOneWidget);
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    controller.selection = const TextSelection(baseOffset: 10, extentOffset: 2);
    await tester.pump();
    expect(find.text('Lines: 2    Words: 3    Ln 1, Col 3'), findsOneWidget);

    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Split'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hide sidebar'));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller,
      same(controller),
    );
    expect(controller.text, '#Hello\nTwo words');
    expect(
      controller.selection,
      const TextSelection(baseOffset: 10, extentOffset: 2),
    );
    expect(find.text('Two words'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text('Lines: 1    Words: 0    Ln 1, Col 1'), findsOneWidget);
  });

  testWidgets(
    'preview renders parsed editor content and updates while typing',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: MdEditor()));
      final editor = find.byType(TextField);
      await tester.enterText(editor, '#Live preview\n\nA **bold** paragraph.');
      await tester.pump();

      expect(find.text('Live preview'), findsOneWidget);
      expect(find.text('A bold paragraph.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.enterText(
        editor,
        '#Updated preview\n\nText **stays live**.',
      );
      await tester.pump();
      expect(find.text('Live preview'), findsNothing);
      expect(find.text('Updated preview'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Text stays live.'),
        150,
        scrollable: find.descendant(
          of: find.byType(MdBlogPreview),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('Text stays live.'), findsOneWidget);

      await tester.tap(find.text('Preview'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Updated preview'), findsOneWidget);
    },
  );

  testWidgets('long documents scroll within the editor pane', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));
    await tester.enterText(
      find.byType(TextField),
      List.generate(100, (index) => 'Line $index').join('\n'),
    );
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style?.fontFamily, 'monospace');
    expect(field.scrollController!.position.maxScrollExtent, greaterThan(0));
    field.scrollController!.jumpTo(0);
    await tester.drag(find.byType(TextField), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(field.scrollController!.offset, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop editor pane has a single scrollbar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows),
        home: const MdEditor(),
      ),
    );
    await tester.tap(find.text('Editor'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      List.generate(100, (index) => 'Line $index').join('\n'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Scrollbar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('divider accumulates drag updates between frames', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));
    final divider = find.byKey(const ValueKey('workspace-divider'));
    final gesture = await tester.startGesture(tester.getCenter(divider));
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    final initialX = tester.getCenter(divider).dx;

    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();

    expect(tester.getCenter(divider).dx - initialX, closeTo(60, 0.1));
    await gesture.moveBy(const Offset(-15, 0));
    await gesture.moveBy(const Offset(-15, 0));
    await tester.pump();
    expect(tester.getCenter(divider).dx - initialX, closeTo(30, 0.1));
    await gesture.up();
  });

  testWidgets('back button fits and returns from a narrow editor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => const MdEditor())),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('frame fits a narrow window in light and dark themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: brightness == Brightness.light
              ? AppTheme.getLightTheme()
              : AppTheme.getDarkTheme(),
          home: const MdEditor(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        brightness,
      );
    }
  });
}
