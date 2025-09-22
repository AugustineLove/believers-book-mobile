import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../db/bible_db.dart';

class BibleChaptersScreen extends StatefulWidget {
  final String book;
  final int bookIndex;
  final Function(int chapter) onChapterSelected;
  final VoidCallback onBack;

  const BibleChaptersScreen({
    super.key,
    required this.book,
    required this.bookIndex,
    required this.onChapterSelected,
    required this.onBack,
  });

  @override
  State<BibleChaptersScreen> createState() => _BibleChaptersScreenState();
}

class _BibleChaptersScreenState extends State<BibleChaptersScreen> {
  List<int> _chapters = [];

  @override
  void initState() {
    super.initState();
    _loadChapters();
  }

  void _loadChapters() async {
    final data = await BibleDB.getChaptersByIndex(widget.bookIndex);
    setState(() {
      _chapters = data;
    });
  }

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
        title: Text(widget.book),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBack,
        ),
        actions: _isTablet(context) ? [Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text("Chapter"),
        )] : null,
        centerTitle: true,
      ),
      body: _chapters.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: GridView.builder(
                itemCount: _chapters.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _getCrossAxisCount(context),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemBuilder: (context, index) {
                  final chapter = _chapters[index];
                  return ElevatedButton(
  onPressed: () => widget.onChapterSelected(chapter),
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
  child: Text(
    "$chapter",
    style: TextStyle(
      fontWeight: FontWeight.w600,
      color: isDark ? Colors.white : primaryColor,
    ),
  ),
);

                },
              ),
            ),
    );
  }
}
