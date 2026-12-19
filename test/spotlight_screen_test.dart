import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/models/post_model.dart';
import 'package:moviewebapp/app/views/spotlight/spotlight_screen.dart';

PostModel post(String id, String content) => PostModel.fromJson({
  'id': id,
  'name': 'Actor $id',
  'content': content,
  'timestamp': '2h',
});

void main() {
  test('filters stories and saves without mutating source posts', () {
    final photoshoot = post('1', 'Portrait collection');
    final backstage = post('2', 'A day on set #BTS');
    final controller = SpotlightController([photoshoot, backstage]);
    addTearDown(controller.dispose);
    controller.selectFilter(SpotlightFilter.behindTheScenes);
    expect(controller.visiblePosts, [backstage]);
    controller.selectFilter(SpotlightFilter.photoshoots);
    expect(controller.visiblePosts, [photoshoot]);
    controller.toggleSaved(photoshoot.id);
    controller.selectFilter(SpotlightFilter.saved);
    expect(controller.visiblePosts, [photoshoot]);
    expect(photoshoot.isBookmarked, isFalse);
    controller.toggleSaved(photoshoot.id);
    expect(controller.visiblePosts, isEmpty);
  });

  testWidgets('shows an empty state', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SpotlightScreen(posts: [])),
    );
    expect(find.text('Spotlight'), findsOneWidget);
    expect(find.text('No stories here yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [375.0, 800.0, 1440.0]) {
    testWidgets('cards fit at width $width and support saved filter', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: SpotlightScreen(posts: [post('1', 'Portrait collection')]),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SpotlightCard), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Save for this session'));
      await tester.pump();
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(find.byType(SpotlightCard), findsOneWidget);
      await tester.tap(find.byTooltip('Remove from saved'));
      await tester.pumpAndSettle();
      expect(find.text('Your collection starts here'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
