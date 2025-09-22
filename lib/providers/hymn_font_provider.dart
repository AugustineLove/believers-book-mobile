import 'package:believers_book/constants/global_constants.dart';
import 'package:flutter/material.dart';

class HymnFontProvider extends ChangeNotifier {
  String _fontFamily = 'Merriweather';
  double _hymnFontSize = 18.0;

  // Define constants for default, min, max, and step
  final double defaultFontSize = 18.0;
  final double minFontSize = 10.0;
  final double maxFontSize = 36.0;
  final double fontSizeStep = 2.0;

  String get fontFamily => _fontFamily;

  // Getter for the current font size
  double get hymnFontSize => _hymnFontSize;

  // Setter to allow external updates (e.g., when loading from Hive)
  set hymnFontSize(double size) {
    if (_hymnFontSize != size) {
      _hymnFontSize = size;
      notifyListeners(); // Notify widgets listening to this provider
    }
  }

  void setFontFamily(String fontFamily) {
    if (_fontFamily != fontFamily) {
      _fontFamily = fontFamily;
      notifyListeners();
    }
  }

  void increaseFontSize() {
    if (_hymnFontSize < maxFontSize) {
      _hymnFontSize += fontSizeStep;
      notifyListeners();
    }
  }

  void decreaseFontSize() {
    if (_hymnFontSize > minFontSize) {
      _hymnFontSize -= fontSizeStep;
      logger.d('New provider font on decrease: $_hymnFontSize');
      notifyListeners();
    }
  }

  void resetFontSize() {
    if (_hymnFontSize != defaultFontSize) {
      _hymnFontSize = defaultFontSize;
      notifyListeners();
    }
  }
}