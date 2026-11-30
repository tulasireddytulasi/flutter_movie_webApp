import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:gal/gal.dart';
import 'package:moviewebapp/app/core/responses/movie_apis.dart';

class ImageDownloadException implements Exception {
  const ImageDownloadException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NativeImageDownload {
  NativeImageDownload._();

  static final _notifications = FlutterLocalNotificationsPlugin();
  static Future<bool?>? _initialization;
  static int _nextId = DateTime.now().millisecondsSinceEpoch % 2147483647;

  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<bool> _prepareNotifications() async {
    try {
      _initialization ??= _notifications.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_download_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      if (await _initialization != true) return false;
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _notifications
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission() ??
            false;
      }
      return await _notifications
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true) ??
          false;
    } catch (error, stackTrace) {
      log(
        'Download notifications unavailable',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  static Future<void> _notify({
    required bool enabled,
    required int id,
    required String title,
    required String body,
    bool downloading = false,
  }) async {
    if (!enabled) return;
    try {
      await _notifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'image_downloads',
            'Image downloads',
            channelDescription: 'Image download and gallery saving status',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            playSound: false,
            enableVibration: false,
            onlyAlertOnce: true,
            ongoing: downloading,
            autoCancel: !downloading,
            showProgress: downloading,
            indeterminate: downloading,
            timeoutAfter: downloading ? 120000 : null,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: false,
            presentBadge: false,
          ),
        ),
      );
    } catch (error, stackTrace) {
      log(
        'Unable to show download status',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  static Future<void> save({
    required String imgUrl,
    required String baseUrl,
  }) async {
    if (!isSupported) {
      throw const ImageDownloadException(
        'Image saving is not supported on this platform.',
      );
    }
    final id = _nextId = (_nextId + 1) % 2147483647;
    final notificationsEnabled = await _prepareNotifications();
    try {
      if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
        throw const ImageDownloadException(
          'Allow photo saving in app settings to download images.',
        );
      }
      await _notify(
        enabled: notificationsEnabled,
        id: id,
        title: 'Downloading image',
        body: 'Downloading the original image to your photo library…',
        downloading: true,
      );
      final bytes = await getImageAPI(
        imgUrl: imgUrl,
        baseUrl: baseUrl,
      ).timeout(const Duration(seconds: 60));
      if (bytes.isEmpty) {
        throw const ImageDownloadException(
          'The image was empty. Please try again.',
        );
      }
      final fileName = Uri.parse(
        imgUrl,
      ).pathSegments.last.replaceFirst(RegExp(r'\.[^.]+$'), '');
      await Gal.putImageBytes(
        bytes,
        name: '${fileName}_${DateTime.now().millisecondsSinceEpoch}',
      );
      await _notify(
        enabled: notificationsEnabled,
        id: id,
        title: 'Download complete',
        body: 'Image saved to your photo library.',
      );
    } catch (error) {
      final message = switch (error) {
        ImageDownloadException(:final message) => message,
        GalException(type: GalExceptionType.permissionDenied) =>
          'Allow photo saving in app settings to download images.',
        GalException(:final type) => type.message,
        _ => 'Unable to download image. Please try again.',
      };
      await _notify(
        enabled: notificationsEnabled,
        id: id,
        title: 'Download failed',
        body: message,
      );
      throw ImageDownloadException(message);
    }
  }
}
