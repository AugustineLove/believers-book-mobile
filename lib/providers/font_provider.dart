

import 'package:flutter/material.dart';

class FontProvider extends ChangeNotifier {
  String _fontFamily = 'Merriweather';
  double appFontSize = 18.0;

  String get fontFamily => _fontFamily;

  void setFontFamily(String fontFamily) {
    if (_fontFamily != fontFamily) {
      _fontFamily = fontFamily;
      notifyListeners();
    }
  }

  void increaseFontSize(){
    appFontSize += 2.0;
    notifyListeners();
  }

  void decreaseFontSize(){
    if (appFontSize > 10.0) {
      appFontSize -= 2.0;
      notifyListeners();
    }
  }
  double get currentFontSize => appFontSize;
  // You can add more methods to manage font styles if needed
}