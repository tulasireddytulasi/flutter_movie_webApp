import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/theme/app_theme.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor.dart';

void main() {
  testWidgets('sidebar and view modes change the visible frame', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));

    expect(find.text('File explorer coming soon'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Preview placeholder'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide sidebar'));
    await tester.pump();
    expect(find.text('File explorer coming soon'), findsNothing);

    await tester.tap(find.text('Editor'));
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Preview placeholder'), findsNothing);

    await tester.tap(find.text('Preview'));
    await tester.pump();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Preview placeholder'), findsOneWidget);

    await tester.tap(find.text('Split'));
    await tester.pump();
    await tester.tap(find.byTooltip('Show sidebar'));
    await tester.pump();
    expect(find.text('File explorer coming soon'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Preview placeholder'), findsOneWidget);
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
    expect(find.text('Preview placeholder'), findsOneWidget);
    expect(
      tester.getSize(find.text('Preview placeholder')).width,
      greaterThan(0),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing updates status and survives layout and view changes', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MdEditor()));
    expect(find.text('Lines: 1    Words: 0    Ln 1, Col 1'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '# Hello\nTwo words');
    await tester.pump();
    expect(find.text('Lines: 2    Words: 4    Ln 2, Col 10'), findsOneWidget);
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    controller.selection = const TextSelection(baseOffset: 10, extentOffset: 2);
    await tester.pump();
    expect(find.text('Lines: 2    Words: 4    Ln 1, Col 3'), findsOneWidget);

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
    expect(controller.text, '# Hello\nTwo words');
    expect(
      controller.selection,
      const TextSelection(baseOffset: 10, extentOffset: 2),
    );
    expect(find.text('Preview placeholder'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text('Lines: 1    Words: 0    Ln 1, Col 1'), findsOneWidget);
  });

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
