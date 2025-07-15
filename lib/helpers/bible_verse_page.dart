// Build rich text for verses with red letter words
import 'dart:ui';

import 'package:flutter/material.dart';

class BibleVerseHelpers {
   List<TextSpan> parseVerseWithRedWords(String text, Color defaultColor, double fontSize) {
  final List<TextSpan> spans = [];
  final RegExp pattern = RegExp(r'‹([^‹›]*)›');
  int currentIndex = 0;

  for (final match in pattern.allMatches(text)) {
    // Add text before the tag
    if (match.start > currentIndex) {
      final beforeText = text.substring(currentIndex, match.start);
      spans.add(TextSpan(
        text: beforeText,
        style: TextStyle(
          color: defaultColor, 
          fontSize: fontSize+2, 
          fontFamily: 'Merriweather',
          height: 1.5,
        ),
      ));
    }

    // Add the text inside the tag with red color
    final redText = match.group(1) ?? '';
    spans.add(TextSpan(
      text: redText,
      style: TextStyle(
        color: Colors.red,
        fontSize: fontSize+2, // Make sure this matches the default font size
        fontFamily: 'Merriweather',
        // Ensure consistent text styling
        height: 1.5,
      ),
    ));

    currentIndex = match.end;
  }

  // Add remaining text after the last tag
  if (currentIndex < text.length) {
    final remainingText = text.substring(currentIndex);
    spans.add(TextSpan(
      text: remainingText,
      style: TextStyle(
        color: defaultColor, 
        fontSize: fontSize+2, 
        fontFamily: 'Merriweather',
        // Ensure consistent text styling
        height: 1.5,
      ),
    ));
  }

  return spans;
}


Widget buildRichText(String text, Color textColor, fontSize) {
  final spans = parseVerseWithRedWords(text, textColor, fontSize);
  return RichText(
    text: TextSpan(
      children: spans,
          ),
  );
}




}