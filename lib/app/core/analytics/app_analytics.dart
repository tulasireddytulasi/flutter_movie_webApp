import 'dart:developer';

import 'package:go_router/go_router.dart';
import 'analytics_bootstrap.dart' if (dart.library.js_interop) 'analytics_bootstrap_web.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Sends usage events to PostHog. Analytics failures are logged and never reach the app.
class AppAnalytics {
  AppAnalytics._();

  // The web build starts PostHog in web/index.html, which repeats these two values.
  static const _projectToken = 'phc_kuJ8aLNaytaxw5wzysZLhJ2gKf4VcoJ4npM3QhUw6tfX';
  static const _host = 'https://us.i.posthog.com';

  static String? _lastScreenPath;

  static const bool isEnabled = true;

  static Future<void> setup() => _run('setup', () async {
    initializeWebAnalytics();
    await Posthog().setup(PostHogConfig(_projectToken)..host = _host);
  });

  /// Reports a screen view each time the visible route changes, including tab switches and pushed detail pages.
  static void trackScreens(GoRouter router) {
    print("App Analytics isEnabled: $isEnabled");
    if (!isEnabled) return;
    router.routerDelegate.addListener(() => _onRouteChanged(router));
  }

  static void _onRouteChanged(GoRouter router) {
    final configuration = router.routerDelegate.currentConfiguration;
    final top = configuration.lastOrNull;
    if (top == null) return;
    // A page opened with push() keeps its own location; the main one still points at the page underneath.
    final matches = top is ImperativeRouteMatch ? top.matches : configuration;
    final path = matches.uri.path;
    if (path == _lastScreenPath) return;
    _lastScreenPath = path;
    final slug = matches.pathParameters['slug'];
    _run(
      'screen',
      () => Posthog().screen(
        screenName: matches.fullPath,
        properties: {'path': path, if (slug != null) 'item_id': extractRowId(slug)},
      ),
    );
  }

  static void identify({required String userId, String? name}) => _run(
    'identify',
    () => Posthog().identify(userId: userId, userProperties: {if (name != null && name.isNotEmpty) 'name': name}),
  );

  /// Stops linking events to the signed-out user.
  static void reset() => _run('reset', () => Posthog().reset());

  static void trailerPlayed(String videoKey) =>
      _run('capture', () => Posthog().capture(eventName: 'trailer played', properties: {'video_key': videoKey}));

  static Future<void> _run(String action, Future<void> Function() call) async {
    if (!isEnabled) return;
    try {
      await call();
    } catch (error, stackTrace) {
      log('PostHog $action failed', error: error, stackTrace: stackTrace);
    }
  }
}
