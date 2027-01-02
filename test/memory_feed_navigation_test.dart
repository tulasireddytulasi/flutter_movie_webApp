import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/views/navigation_menu/custom_bottom_navbar_2.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/models/post_model.dart';
import 'package:moviewebapp/app/bloc/settings/settings_bloc.dart';
import 'package:moviewebapp/app/views/twitter_ui/sci_fi_feed_screen.dart';
import 'package:moviewebapp/app/views/twitter_ui/widgets/transmission_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('feed retains nearby cards and releases distant cards', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final posts = List.generate(
      40,
      (index) => PostModel(
        id: 'memory-$index',
        name: 'Memory $index',
        handle: '@memory',
        avatarUrl: '',
        timestamp: 'Now',
        content: List.filled(index.isEven ? 10 : 12, 'A memory from the feed').join('\n'),
        imageUrls: const [],
        replyCount: 0,
        repostCount: 0,
        likeCount: 0,
        viewCount: 0,
      ),
    );
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => SettingsBloc(),
        child: MaterialApp(home: SciFiFeedScreen(posts: posts)),
      ),
    );
    await tester.pumpAndSettle();
    final first = tester.element(find.byType(TransmissionCard).first);
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.byKey(const ValueKey('memory-4')), 300, scrollable: scrollable);
    await tester.pumpAndSettle();
    expect(first.mounted, isTrue);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('memory-20')), 300, scrollable: scrollable);
    await tester.pumpAndSettle();
    expect(first.mounted, isFalse);
    expect(find.byType(TransmissionCard, skipOffstage: false).evaluate().length, lessThan(20));
    final list = tester.widget<ListView>(find.byType(ListView));
    list.controller!.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('MEM 001'), findsOneWidget);
    expect(first.mounted, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('shell destinations keep Memory Feed before Blogs and Search separate', () {
    final shell = appRouter.configuration.routes.whereType<StatefulShellRoute>().single;
    expect(shell.branches.map((branch) => (branch.routes.first as GoRoute).path), [
      '/',
      '/movies',
      '/people',
      '/memory-feed',
      '/blogs',
      '/search',
    ]);
    final feedRoute = shell.branches[3].routes.first as GoRoute;
    expect(feedRoute.builder, isNotNull);
  });

  testWidgets('mobile destinations fit and selection follows parent state', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final selected = ValueNotifier(2);
    addTearDown(selected.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ValueListenableBuilder<int>(
            valueListenable: selected,
            builder: (context, index, child) => CustomBottomNavigationBar(
              defaultSelectedIndex: index,
              titles: const ['Home', 'Movies', 'People', 'Memory Feed', 'Blogs'],
              imgUrls: const ['', '', '', '', ''],
              icons: const [Icons.home, Icons.movie, Icons.people, Icons.photo_library_outlined, Icons.article],
              onChange: (value) => selected.value = value,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Memory Feed'), findsOneWidget);
    expect(find.text('Search'), findsNothing);
    await tester.tap(find.text('Memory Feed'));
    await tester.pumpAndSettle();
    expect(selected.value, 3);
    expect(tester.widget<CustomBottomNavigationBar>(find.byType(CustomBottomNavigationBar)).defaultSelectedIndex, 3);
    selected.value = 4;
    await tester.pumpAndSettle();
    expect(tester.widget<CustomBottomNavigationBar>(find.byType(CustomBottomNavigationBar)).defaultSelectedIndex, 4);
    expect(tester.takeException(), isNull);
  });
}
