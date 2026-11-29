import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/responses/movie_apis.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:moviewebapp/app/views/share_dialog.dart';

class UniversalProvider extends ChangeNotifier {
  static String buildShareUrl({
    required String id,
    required String name,
    required bool isMovie,
  }) {
    final title = isMovie ? name.toLowerCase() : name;
    final slug = title
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return Uri.https(
      'thefridaymovies.com',
      '/${isMovie ? 'movie' : 'people'}/$id-${slug.isEmpty ? 'details' : slug}',
    ).toString();
  }

  bool _isShareButtonClicked = false;

  bool get isShareButtonClicked => _isShareButtonClicked;

  set setShareButtonClicked(bool val) => _isShareButtonClicked = val;

  // Share Image with text
  Future<bool> shareImage({
    required BuildContext context,
    required String baseUrl,
    required String imgUrl,
    required String descText,
    required String shareUrl,
    Rect? sharePositionOrigin,
  }) async {
    if (_isShareButtonClicked) return false;
    _isShareButtonClicked = true;

    try {
      if (kIsWeb) {
        if (!context.mounted) return false;
        await ShareDialog.show(context, url: shareUrl, text: descText);
        return false;
      }

      final bytes = await getImageAPI(imgUrl: imgUrl, baseUrl: baseUrl);
      if (bytes.isEmpty) return false;

      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'image/jpeg')],
          fileNameOverrides: ['image.jpg'],
          text: descText.isEmpty ? null : descText,
          sharePositionOrigin: sharePositionOrigin,
          downloadFallbackEnabled: true,
        ),
      );
      if (result.status == ShareResultStatus.success) {
        log('Thank you for sharing the picture!');
        return true;
      }
      return false;
    } catch (e, m) {
      log('Error shareImage: $e');
      log('Error Stack shareImage: $m');
      return false;
    } finally {
      _isShareButtonClicked = false;
    }
  }
}
