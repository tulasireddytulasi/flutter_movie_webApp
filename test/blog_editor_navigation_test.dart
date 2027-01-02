import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/bloc/settings/settings_bloc.dart';
import 'package:moviewebapp/app/providers/auth_session.dart';
import 'package:moviewebapp/app/views/blogs_screen/blogs_screen.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

class _GuestAuthSession extends ChangeNotifier implements AuthSession {
  @override
  final Client client = Client();

  @override
  AsyncSnapshot<models.User?> get state =>
      const AsyncSnapshot.withData(ConnectionState.done, null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('blog action opens the editor and returns to the blog screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(550, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final editorRoute = appRouter.configuration.routes
        .whereType<GoRoute>()
        .singleWhere((route) => route.path == '/markdown-editor');
    final router = GoRouter(
      initialLocation: '/blogs',
      routes: [
        GoRoute(
          path: '/blogs',
          builder: (context, state) => const BlogsScreen(),
        ),
        editorRoute,
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          BlocProvider(create: (_) => SettingsBloc()),
          ChangeNotifierProvider<AuthSession>(
            create: (_) => _GuestAuthSession(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open Markdown editor'));
    await tester.pumpAndSettle();

    expect(find.byType(MdEditor), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(BlogsScreen), findsOneWidget);
    expect(find.byTooltip('Open Markdown editor'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/blogs');
    expect(tester.takeException(), isNull);
  });
}
