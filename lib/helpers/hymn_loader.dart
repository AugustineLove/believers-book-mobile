import 'dart:convert';
import 'package:believers_book/constants/global_constants.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/hymn.dart';

class HymnLoader {
  static Future<List<Hymn>> loadAllHymns() async {
    final manifestContent = await rootBundle.loadString('AssetManifest.json');
    final Map<String, dynamic> manifestMap = json.decode(manifestContent);

    final hymnFiles = manifestMap.keys
        .where((key) => key.contains('assets/hymns/') && key.endsWith('.txt'))
        .toList();

    List<Hymn> hymns = [];

    for (String path in hymnFiles) {
      final raw = await rootBundle.loadString(path);
      final filename = path.split('/').last;
      final parts = filename.split(' ');
      final number = int.tryParse(parts[0]) ?? 0;
      final title = parts.sublist(1).join(' ').replaceAll('.txt', '');

      hymns.add(Hymn(number: number, title: title, content: raw));
    }

    // Optional: sort by number
    hymns.sort((a, b) => a.number.compareTo(b.number));
    
    return hymns;
  }
}
