import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/db/bible_db.dart';
import 'package:believers_book/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class BibleVerseSelectorScreen extends StatelessWidget {
  final String book;
  final int bookIndex;
  final int chapter;
  final Function(int verse) onVerseSelected;

  const BibleVerseSelectorScreen({
    super.key,
    required this.book,
    required this.bookIndex,
    required this.chapter,
    required this.onVerseSelected,
  });

bool _isTablet(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    return shortestSide >= 600;
  }
int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth >= 1200) return 13;
    if (screenWidth >= 800) return 11;
    if (screenWidth >= 600) return 9;
    return 5;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);
    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? darkScaffold : primaryColor,
        title: Text("${book} ${chapter}"), centerTitle: true,
      actions: _isTablet(context) ? [Padding(
        padding: const EdgeInsets.all(8.0),
        child: Text("Verse"),
      )] : null,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: BibleDB.getVersesByIndex(bookIndex, chapter),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final verses = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _getCrossAxisCount(context),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: verses.length,
              itemBuilder: (context, index) {
                final verse = verses[index]['verse'];
                return ElevatedButton(
                  onPressed: () => onVerseSelected(verse),
                  style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                // backgroundColor: Theme.of(context).colorScheme.background,
                // foregroundColor: Theme.of(context).colorScheme.onBackground,
                backgroundColor: isDark ? darkScaffold : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isDark? Colors.white : primaryColor,
                  ),
                ),
              ),
                  child: Text("$verse", style: TextStyle(color: isDark? Colors.white : primaryColor),),
                );
                
              },
            ),
          );
        },
      ),
    );
  }
}
