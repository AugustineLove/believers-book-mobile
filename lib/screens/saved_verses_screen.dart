import 'package:believers_book/constants/bible_books.dart';
import 'package:believers_book/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../db/bible_db.dart';
import 'bible_verses_screen.dart';

class SavedVersesScreen extends StatelessWidget {
  const SavedVersesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bookmarkBox = Hive.box('bibleBookmarks');
    final highlightBox = Hive.box('bibleHighlights');

    final Set<_SavedVerse> savedVerses = {};

    // Load bookmarks
    for (var key in bookmarkBox.keys) {
      final verseNumbers = bookmarkBox.get(key, defaultValue: []);
      for (var verse in verseNumbers) {
        savedVerses.add(_SavedVerse.fromKey(key, int.parse(verse)));
      }
    }

    // Load highlights
    for (var key in highlightBox.keys) {
      final highlights = highlightBox.get(key);
      if (highlights is Map) {
        highlights.forEach((verse, _) {
          savedVerses.add(_SavedVerse.fromKey(key, int.parse(verse)));
        });
      }
    }

    final sorted = savedVerses.toList()
      ..sort((a, b) {
        int result = a.bookIndex.compareTo(b.bookIndex);
        return result != 0 ? result : a.chapter.compareTo(b.chapter);
      });

      bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark? darkScaffold : Colors.white,
      appBar: AppBar(
        title: const Text("Saved Verses"),
        backgroundColor: isDark? darkScaffold : primaryColor,
        iconTheme: Theme.of(context).appBarTheme.iconTheme ?? const IconThemeData(color: Colors.white),
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle ??
            const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: sorted.isEmpty
          ? const Center(child: Text("No saved verses yet."))
          : ListView.builder(
              itemCount: sorted.length,
              itemBuilder: (context, index) {
                final item = sorted[index];
                return FutureBuilder<List<Map<String, dynamic>>>(
                  future: BibleDB.getVersesByIndex(item.bookIndex, item.chapter),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox.shrink();
                    final verse = snapshot.data!.firstWhere(
                        (v) => v['verse'] == item.verse,
                        orElse: () => {});
                    return ListTile(
                      title: Text("📖 ${item.book} ${item.chapter}:${item.verse}"),
                      subtitle: Text(
                        verse['text'] ?? '',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BibleVersesScreen(
                              bookIndex: item.bookIndex,
                              book: item.book,
                              chapter: item.chapter,
                              initialVerse: item.verse,
                              onBack: () => Navigator.pop(context),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
    );
  }
}

// Helper class to represent a saved verse
class _SavedVerse {
  final int bookIndex;
  final String book;
  final int chapter;
  final int verse;

  _SavedVerse({
    required this.bookIndex,
    required this.book,
    required this.chapter,
    required this.verse,
  });

  factory _SavedVerse.fromKey(String key, int verse) {
    final parts = key.split('-'); // "1-2" => bookIndex = 1, chapter = 2
    final bookIndex = int.parse(parts[0]);
    final chapter = int.parse(parts[1]);
    final book = bibleBookNames[bookIndex - 1]; // Ensure you import this

    return _SavedVerse(
      bookIndex: bookIndex,
      book: book,
      chapter: chapter,
      verse: verse,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _SavedVerse &&
      other.bookIndex == bookIndex &&
      other.chapter == chapter &&
      other.verse == verse;

  @override
  int get hashCode => bookIndex.hashCode ^ chapter.hashCode ^ verse.hashCode;
}
