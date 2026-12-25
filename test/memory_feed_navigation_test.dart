import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/views/navigation_menu/custom_bottom_navbar_2.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('shell destinations keep Memory Feed before Blogs and Search separate', () {
    final shell = appRouter.configuration.routes.whereType<StatefulShellRoute>().single;
    expect(shell.branches.map((branch) => (branch.routes.first as GoRoute).path),
        ['/', '/movies', '/people', '/memory-feed', '/blogs', '/search']);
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
    await tester.pumpWidget(MaterialApp(home: Scaffold(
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
    )));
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
