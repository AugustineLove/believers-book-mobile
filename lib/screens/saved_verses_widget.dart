import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../db/bible_db.dart';
import '../constants/bible_books.dart'; // must contain book names

class SavedVersesWidget extends StatefulWidget {
  const SavedVersesWidget({super.key});

  @override
  State<SavedVersesWidget> createState() => _SavedVersesWidgetState();
}

class _SavedVersesWidgetState extends State<SavedVersesWidget> {
  List<Map<String, dynamic>> _bookmarks = [];
  List<Map<String, dynamic>> _highlights = [];

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  void _loadSaved() async {
    final bookmarkBox = Hive.box('bibleBookmarks');
    final highlightBox = Hive.box('bibleHighlights');

    List<Map<String, dynamic>> allBookmarks = [];
    List<Map<String, dynamic>> allHighlights = [];

    for (var key in bookmarkBox.keys) {
      final parts = key.toString().split("-");
      if (parts.length != 2) continue;

      final bookIndex = int.tryParse(parts[0]);
      final chapter = int.tryParse(parts[1]);

      if (bookIndex == null || chapter == null) continue;

      final verses = List.from(bookmarkBox.get(key, defaultValue: []));
      final data = await BibleDB.getVersesByIndex(bookIndex, chapter);

      for (var v in data) {
        if (verses.contains(v['verse'].toString())) {
          allBookmarks.add({
            'book': bibleBookNames[bookIndex - 1],
            'chapter': chapter,
            'verse': v['verse'],
            'text': v['text'],
          });
        }
      }
    }

    for (var key in highlightBox.keys) {
      final parts = key.toString().split("-");
      if (parts.length != 2) continue;

      final bookIndex = int.tryParse(parts[0]);
      final chapter = int.tryParse(parts[1]);

      if (bookIndex == null || chapter == null) continue;
      print('Loaded key: $key');
print('Bookmarks: ${bookmarkBox.get(key)}');
print('Highlights: ${highlightBox.get(key)}');

      final map = highlightBox.get(key) as Map;
      final data = await BibleDB.getVersesByIndex(bookIndex, chapter);

      map.forEach((verseKey, hex) {
        final match = data.firstWhere(
          (v) => v['verse'].toString() == verseKey.toString(),
          orElse: () => {},
        );
        if (match != null) {
          allHighlights.add({
            'book': bibleBookNames[bookIndex - 1],
            'chapter': chapter,
            'verse': match['verse'],
            'text': match['text'],
            'color': Color(int.parse(hex)),
          });
        }
      });
    }

    setState(() {
      _bookmarks = allBookmarks;
      _highlights = allHighlights;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_bookmarks.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text("🔖 Bookmarks", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          ..._bookmarks.map((v) => _buildVerseTile(v, null, isDark)),
        ],
        if (_highlights.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text("🖍 Highlights", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          ..._highlights.map((v) => _buildVerseTile(v, v['color'], isDark)),
        ],
        if (_bookmarks.isEmpty && _highlights.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 32),
            child: Center(child: Text("No saved verses yet.")),
          ),
      ],
    );
  }

  Widget _buildVerseTile(Map<String, dynamic> v, Color? highlightColor, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: highlightColor ?? (isDark ? const Color(0xFF1F1F1F) : Colors.grey.shade100),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        title: Text(
          "${v['book']} ${v['chapter']}:${v['verse']}",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(v['text']),
      ),
    );
  }
}
