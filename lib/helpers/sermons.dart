import 'package:believers_book/constants/colors.dart';
import 'package:flutter/material.dart';

List<TextSpan> formatSermonToSpans(String rawText, BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final formatted = rawText.replaceAllMapped(
    RegExp(r'(\s)?(\d+)\s'), // Newline before verse numbers
    (match) => '${match[2]} ',
  );

  final regex = RegExp(r'\[.*?\]'); // Matches text inside square brackets
  final spans = <TextSpan>[];
  int lastIndex = 0;

  regex.allMatches(formatted).forEach((match) {
    // Normal text before the bracket
    if (match.start > lastIndex) {
      spans.add(TextSpan(
        text: formatted.substring(lastIndex, match.start),
        style: TextStyle(color: isDark ? Colors.white  : Colors.black,),
      ));
    }

    // Bracketed text with italic + dim color
    spans.add(TextSpan(
      text: formatted.substring(match.start, match.end),
      style: TextStyle(
        fontStyle: FontStyle.italic,
        color: isDark ? Colors.amber : primaryColor,
       
      ),
    ));

    lastIndex = match.end;
  });

  // Remaining text after last bracket
  if (lastIndex < formatted.length) {
    spans.add(TextSpan(
      text: formatted.substring(lastIndex),
      style: TextStyle(color: isDark ? Colors.white  : Colors.black,
     
      ),
    ));
  }

  return spans;
}