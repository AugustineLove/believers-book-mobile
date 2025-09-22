import 'package:flutter/material.dart';
import 'package:logger/logger.dart';

final logger = Logger();

final appFontSize =  18.0;

class AppConstants {

  static bool isDark(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }
}

final appConstant = AppConstants();