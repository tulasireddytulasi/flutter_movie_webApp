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
    expect(find.text('Editor placeholder'), findsOneWidget);
    expect(find.text('Preview placeholder'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide sidebar'));
    await tester.pump();
    expect(find.text('File explorer coming soon'), findsNothing);

    await tester.tap(find.text('Editor'));
    await tester.pump();
    expect(find.text('Editor placeholder'), findsOneWidget);
    expect(find.text('Preview placeholder'), findsNothing);

    await tester.tap(find.text('Preview'));
    await tester.pump();
    expect(find.text('Editor placeholder'), findsNothing);
    expect(find.text('Preview placeholder'), findsOneWidget);

    await tester.tap(find.text('Split'));
    await tester.pump();
    await tester.tap(find.byTooltip('Show sidebar'));
    await tester.pump();
    expect(find.text('File explorer coming soon'), findsOneWidget);
    expect(find.text('Editor placeholder'), findsOneWidget);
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
