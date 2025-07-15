import 'package:believers_book/constants/group_book_colors.dart';
import 'package:believers_book/services/connectivity_listener.dart';
import 'package:flutter/material.dart';
import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/db/bible_db.dart';

class BibleNavigationDialog extends StatefulWidget {
  final int currentBookIndex;
  final int currentChapter;
  final List<String> allBooks;
  final Function(int bookIndex, String book, int chapter, int? verse) onNavigate;

  const BibleNavigationDialog({
    super.key,
    required this.currentBookIndex,
    required this.currentChapter,
    required this.allBooks,
    required this.onNavigate,
  });

  @override
  State<BibleNavigationDialog> createState() => _BibleNavigationDialogState();
}

class _BibleNavigationDialogState extends State<BibleNavigationDialog>
    with TickerProviderStateMixin {
  late TabController _tabController;

  late int selectedBookIndex;
  late String selectedBook;
  late int selectedChapter;
  int? selectedVerse;

  List<int> availableChapters = [];
  List<int> availableVerses = [];

  bool isLoadingChapters = false;
  bool isLoadingVerses = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    selectedBookIndex = widget.currentBookIndex -1;
    selectedBook = widget.allBooks[selectedBookIndex];
    selectedChapter = widget.currentChapter;
    _loadChapters(selectedBookIndex);
    
    listenForNetworkAndRetryToken();

    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadChapters(int bookIndex) async {
    setState(() => isLoadingChapters = true);
    try {
      final chapters = await BibleDB.getChaptersByIndex(bookIndex + 1);
      setState(() {
        selectedBookIndex = bookIndex + 1;
        availableChapters = chapters;
        if (!availableChapters.contains(selectedChapter)) {
          selectedChapter = availableChapters.first;
        }
      });
    } catch (e) {
      print("Error loading chapters: $e");
      setState(() {
        availableChapters = [];
      });
    } finally {
      setState(() => isLoadingChapters = false);
    }
  }

  Future<void> _loadVerses(int bookIndex, int chapter) async {
    setState(() => isLoadingVerses = true);
    try {
      final verseData = await BibleDB.getVersesByIndex(selectedBookIndex, chapter);
      setState(() {
        availableVerses = verseData.map<int>((v) => v['verse'] as int).toList();
        selectedVerse = null;
      });
    } catch (e) {
      print("Error loading verses: $e");
      setState(() => availableVerses = []);
    } finally {
      setState(() => isLoadingVerses = false);
    }
  }

  void _onBookSelected(int index) {
    setState(() {
      selectedBookIndex = index;
      selectedBook = widget.allBooks[index];
      selectedChapter = 1;
      selectedVerse = null;
    });
    _loadChapters(index);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _tabController.animateTo(1);
    });
  }

  void _onChapterSelected(int chapter) {
    setState(() {
      selectedChapter = chapter;
      selectedVerse = null;
    });
    _loadVerses(selectedBookIndex, chapter);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _tabController.animateTo(2);
    });
  }

  void _onVerseSelected(int verse) {
    setState(() => selectedVerse = verse);
    Navigator.pop(context);
    widget.onNavigate(selectedBookIndex, selectedBook, selectedChapter, selectedVerse);
  }

  void _onNavigatePressed() {
    Navigator.pop(context);
    widget.onNavigate(selectedBookIndex, selectedBook, selectedChapter, selectedVerse);
  }

  bool _isTablet(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    return shortestSide >= 600;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const  Color.fromARGB(255, 37, 37, 37) : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    selectedVerse != null
                        ? "$selectedBook $selectedChapter:$selectedVerse"
                        : "$selectedBook $selectedChapter",
                    style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black54,),
                  ),
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 16),

            // Tab Bar
            TabBar(
              controller: _tabController,
              labelColor: isDark ? yellowColor : primaryColor,
              unselectedLabelColor: isDark ? Colors.white : Colors.black,
              indicatorColor: isDark ? lightBackgroundColor : primaryColor,
              tabs: const [Tab(text: 'Book'), Tab(text: 'Chapter'), Tab(text: 'Verse')],
            ),

            // Content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildSplitBookGrid(),
                  _buildChaptersTab(),
                  _buildVersesTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

 Widget _buildSplitBookGrid() {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  // Separate the books
  final oldTestament = widget.allBooks.sublist(0, 39);
  final newTestament = widget.allBooks.sublist(39);

  return SingleChildScrollView(
    padding: const EdgeInsets.all(8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Old Testament books in a Wrap
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(oldTestament.length, (index) {
            final book = oldTestament[index];
            final isSelected = index == selectedBookIndex - 1;
            final isSelectedAndDark = isSelected && isDark;
            final isSelectedAndLight = isSelected && !isDark;

            return _buildBookTile(book, index, isSelected, isSelectedAndDark, isSelectedAndLight);
          }),
        ),

        const SizedBox(height: 24),

        // Divider after Malachi
        Row(
          children: [
            Expanded(child: Divider(thickness: 1)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                "NEW TESTAMENT",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(child: Divider(thickness: 1)),
          ],
        ),

        const SizedBox(height: 16),

        // New Testament books in a Wrap
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(newTestament.length, (index) {
            final actualIndex = index + 39;
            final book = newTestament[index];
            final isSelected = actualIndex == selectedBookIndex - 1;
            final isSelectedAndDark = isSelected && isDark;
            final isSelectedAndLight = isSelected && !isDark;

            return _buildBookTile(book, actualIndex, isSelected, isSelectedAndDark, isSelectedAndLight);
          }),
        ),
      ],
    ),
  );
}

// Extracted tile builder for reuse
Widget _buildBookTile(String book, int index, bool isSelected, bool isSelectedAndDark, bool isSelectedAndLight) {
  return InkWell(
    onTap: () => _onBookSelected(index),
    child: Container(
      width: 70, // Adjust width for your layout
      height: 70,
      decoration: BoxDecoration(
        color: isSelectedAndDark
            ? yellowColor
            : isSelectedAndLight
                ? primaryColor
                : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelectedAndDark
              ? yellowColor
              : isSelectedAndLight
                  ? primaryColor
                  : groupBookByColors(index),
        ),
      ),
      child: Center(
        child: Text(
          book.replaceAll(' ', '').substring(0, 3).toUpperCase(),
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelectedAndDark
                ? Colors.black
                : isSelectedAndLight
                    ? Colors.white
                    : null,
          ),
        ),
      ),
    ),
  );
}





  Widget _buildBooksTab() {
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _isTablet(context) ? 7 : 5,
        childAspectRatio: 1.5,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: widget.allBooks.length,
      itemBuilder: (context, index) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final book = widget.allBooks[index];
        final isSelected = index == selectedBookIndex - 1;

         final isSelectedAndDark = isSelected && isDark;
        final isSelectedAndLight = isSelected && !isDark;

        return InkWell(
          onTap: () => _onBookSelected(index),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              decoration: BoxDecoration(
                color: isSelectedAndDark ? yellowColor : isSelectedAndLight ? primaryColor : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelectedAndDark ? yellowColor: isSelectedAndLight ? primaryColor : groupBookByColors(index)),
              ),
              child: Center(
                child: Text(
                    book.replaceAll(' ', '').substring(0, 3).toUpperCase(),
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelectedAndDark ? Colors.black : isSelectedAndLight ? Colors.white : null,
                    ),
                  ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChaptersTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isLoadingChapters) return const Center(child: CircularProgressIndicator());
    if (availableChapters.isEmpty) return const Center(child: Text("No chapters available"));

    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _isTablet(context) ? 7 : 4,
        childAspectRatio: 1.5,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: availableChapters.length,
      itemBuilder: (context, index) {
        final chapter = availableChapters[index];
        final isSelected = chapter == selectedChapter;

        final isSelectedAndDark = isSelected && isDark;
        final isSelectedAndLight = isSelected && !isDark;
        final isNotSelectedAndLight = !isSelected && !isDark;

        return InkWell(
          onTap: () => _onChapterSelected(chapter),
          child: Padding(
            padding: const EdgeInsets.all(5.0),
            child: Container(
              decoration: BoxDecoration(
                color: isSelectedAndDark ? yellowColor : isSelectedAndLight ? primaryColor : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isSelectedAndDark ? Colors.black : isSelectedAndLight ? primaryColor : Colors.grey[300]!),
              ),
              child: Center(
                child: Text(
                  chapter.toString(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isSelectedAndDark ? Colors.black : isSelectedAndLight ? Colors.white : isNotSelectedAndLight ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVersesTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isLoadingVerses) return const Center(child: CircularProgressIndicator());
    if (availableVerses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("No verses loaded"),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: () => _loadVerses(selectedBookIndex, selectedChapter), child: Text("Load Verses", style: TextStyle(color: isDark ? Colors.white : Colors.black))),
          ],
        ),
      );
    }

    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _isTablet(context) ? 7 : 4,
        childAspectRatio: 1.5,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: availableVerses.length,
      itemBuilder: (context, index) {
        final verse = availableVerses[index];
        final isSelected = verse == selectedVerse;

        final isSelectedAndDark = isSelected && isDark;
        final isSelectedAndLight = isSelected && !isDark;
        final isNotSelectedAndLight = !isSelected && !isDark;

        return InkWell(
          onTap: () => _onVerseSelected(verse),
          child: Padding(
            padding: const EdgeInsets.all(5.0),
            child: Container(
              decoration: BoxDecoration(
                color: isSelectedAndDark ? yellowColor : isSelectedAndLight ? primaryColor.withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isSelectedAndDark ? Colors.black : Colors.grey[300]!),
              ),
              child: Center(
                child: Text(
                  verse.toString(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isSelectedAndDark ? Colors.black : isSelectedAndLight ? Colors.white : isNotSelectedAndLight ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
