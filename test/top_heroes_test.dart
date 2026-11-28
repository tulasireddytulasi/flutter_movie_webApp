import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/models/popular_actors_model.dart';
import 'package:moviewebapp/app/providers/people_provider.dart';
import 'package:moviewebapp/app/views/dashboard/widgets/top_heroes.dart';
import 'package:provider/provider.dart';

class _FakePeopleProvider extends PeopleProvider {
  final List<String?> requests = [];
  bool fail = false;

  @override
  Future<PeoplePage> fetchPopularPeoplePage({
    String? cursorAfter,
    bool actingOnly = false,
  }) async {
    expect(actingOnly, isTrue);
    requests.add(cursorAfter);
    if (fail) throw StateError('Test failure');
    return (
      actors: List.generate(
        24,
        (index) => Actors(id: index + 1, name: 'Actor ${index + 1}'),
      ),
      nextCursor: cursorAfter == null ? 'next' : null,
    );
  }
}

void main() {
  Future<void> showWidget(
    WidgetTester tester,
    _FakePeopleProvider provider,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider<PeopleProvider>.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: TopHeroes())),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows only 20 actors without requesting another batch', (
    tester,
  ) async {
    final provider = _FakePeopleProvider();
    await showWidget(tester, provider);

    expect(find.text('Top HollyWood Actors'), findsOneWidget);
    expect(find.text('Actor 1'), findsOneWidget);
    expect(find.text('Actor 4'), findsOneWidget);
    expect(provider.requests, [null]);

    await tester.tap(find.byTooltip('Next actors'));
    await tester.pumpAndSettle();
    expect(find.text('Actor 5'), findsOneWidget);
    expect(provider.requests, [null]);

    await tester.tap(find.byTooltip('Next actors'));
    await tester.pumpAndSettle();
    expect(find.text('Actor 9'), findsOneWidget);
    for (var page = 3; page <= 4; page++) {
      await tester.tap(find.byTooltip('Next actors'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Actor 20'), findsOneWidget);
    expect(find.text('Actor 21'), findsNothing);
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is IconButton && widget.tooltip == 'Next actors',
            ),
          )
          .onPressed,
      isNull,
    );
    expect(provider.requests, [null]);
  });

  testWidgets('offers retry when actor loading fails', (tester) async {
    final provider = _FakePeopleProvider()..fail = true;
    await showWidget(tester, provider);
    expect(find.text('Unable to load actors.'), findsOneWidget);

    provider.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.text('Actor 1'), findsOneWidget);
    expect(provider.requests, [null, null]);
  });

  testWidgets('shows four cards in two rows on mobile', (tester) async {
    final provider = _FakePeopleProvider();
    await showWidget(tester, provider);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 48, bottom: 24);
    addTearDown(tester.view.resetPadding);
    await tester.pump();

    expect(find.text('Actor 1'), findsOneWidget);
    expect(find.text('Actor 4'), findsOneWidget);
    final gridBounds = tester.getRect(find.byType(GridView).first);
    for (final name in ['Actor 3', 'Actor 4']) {
      final nameBounds = tester.getRect(find.text(name));
      expect(nameBounds.bottom, lessThanOrEqualTo(gridBounds.bottom));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps a gap between cards while swiping pages', (tester) async {
    await showWidget(tester, _FakePeopleProvider());
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await gesture.moveBy(const Offset(-150, 0));
    await tester.pump();

    final currentCard = tester.getRect(
      find
          .ancestor(of: find.text('Actor 2'), matching: find.byType(Material))
          .first,
    );
    final nextCard = tester.getRect(
      find
          .ancestor(of: find.text('Actor 5'), matching: find.byType(Material))
          .first,
    );
    expect(nextCard.left - currentCard.right, closeTo(10, 0.01));

    await gesture.up();
    await tester.pumpAndSettle();
  });
}
