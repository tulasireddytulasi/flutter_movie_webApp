import 'package:flutter/foundation.dart';

/// Global toggle for the sci-fi monochrome look. When enabled, media in
/// "manifest" surfaces (actors grid, memory feed) renders grayscale.
class DesaturationProvider extends ChangeNotifier {
  bool _enabled = true;

  bool get enabled => _enabled;

  void setEnabled(bool value) {
    if (value == _enabled) return;
    _enabled = value;
    notifyListeners();
  }
}
