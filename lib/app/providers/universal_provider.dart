import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/responses/movie_apis.dart';
import 'package:share_plus/share_plus.dart';

class UniversalProvider extends ChangeNotifier {
  bool _isShareButtonClicked = false;

  bool get isShareButtonClicked => _isShareButtonClicked;

  set setShareButtonClicked(bool val) => _isShareButtonClicked = val;

  // Share Image with text
  Future<bool> shareImage({
    required String baseUrl,
    required String imgUrl,
    required String descText,
    Rect? sharePositionOrigin,
  }) async {
    if (_isShareButtonClicked) return false;
    _isShareButtonClicked = true;

    try {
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
