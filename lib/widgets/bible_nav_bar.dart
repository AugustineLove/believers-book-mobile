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

int _selectedTestamentIndex = 0; // 0 = Old, 1 = New


  Widget _buildTestamentToggle(int index, String label) {
  final isSelected = _selectedTestamentIndex == index;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return GestureDetector(
    onTap: () {
      setState(() {
        _selectedTestamentIndex = index;
      });
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected
            ? (isDark ? yellowColor.withOpacity(0.2) : primaryColor.withOpacity(0.1))
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isSelected
              ? (isDark ? yellowColor : primaryColor)
              : (isDark ? Colors.white : Colors.black54),
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}



  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _isTablet(context) ? Dialog(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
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
                 _buildTabSplitBookGrid(),
                  _buildChaptersTab(),
                  _buildVersesTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    ): Container(
  width: MediaQuery.of(context).size.width * 0.9,
  height: MediaQuery.of(context).size.height * 0.7,
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: isDark ? darkScaffold : Colors.white,
    borderRadius: BorderRadius.circular(16),
  ),
  child: Column(
    children: [
      const SizedBox(height: 20),

      // Header
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              selectedVerse != null
                  ? "$selectedBook $selectedChapter:$selectedVerse"
                  : "$selectedBook $selectedChapter",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      const SizedBox(height: 16),

      // TabBar
      TabBar(
        controller: _tabController,
        labelColor: isDark ? yellowColor : primaryColor,
        unselectedLabelColor: isDark ? Colors.white : Colors.black,
        indicatorColor: isDark ? lightBackgroundColor : primaryColor,
        tabs: const [
          Tab(text: 'Book'),
          Tab(text: 'Chapter'),
          Tab(text: 'Verse'),
        ],
      ),

      // Content
      Expanded(
        child: TabBarView(
          controller: _tabController,
          children: [

            // ✅ BOOK TAB (with bottom testament toggle)
            Column(
              children: [
                Expanded(child: _buildSplitBookGrid()),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildTestamentToggle(0, 'Old Testament'),
                    const SizedBox(width: 16),
                    _buildTestamentToggle(1, 'New Testament'),
                  ],
                ),
              ],
            ),
            _buildChaptersTab(),
            _buildVersesTab(),
          ],
        ),
      ),
    ],
  ),
);

     
  }

  Widget _buildTabSplitBookGrid() {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final isTablet = _isTablet(context);

  // Separate the books
  final oldTestament = widget.allBooks.sublist(0, 39);
  final newTestament = widget.allBooks.sublist(39);

  return SingleChildScrollView(
    padding: const EdgeInsets.all(8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: List.generate(oldTestament.length, (index) {
                  final book = oldTestament[index]; 
                  final isSelected = index == selectedBookIndex - 1;
                  return _buildBookTile(book, index, isSelected, isDark, isTablet);
                }),
              )
            ,
        const SizedBox(height: 24),

        // Divider after Malachi
        Row(
          children: [
            const Expanded(child: Divider(thickness: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                "NEW TESTAMENT",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodyLarge?.color, // Adapt to theme
                ),
              ),
            ),
            const Expanded(child: Divider(thickness: 1)),
          ],
        ),

        const SizedBox(height: 16),

         Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center, // Center the items in the wrap
                children: List.generate(newTestament.length, (index) {
                  final actualIndex = index + 39; // Adjust index for combined list
                  final book = newTestament[index];
                  final isSelected = actualIndex == selectedBookIndex - 1;
                  return _buildBookTile(book, actualIndex, isSelected, isDark, isTablet);
                }),
              )
            
      ],
    ),
  );
}

 Widget _buildSplitBookGrid() {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final isTablet = _isTablet(context);

  // Separate the books
  final oldTestament = widget.allBooks.sublist(0, 39);
  final newTestament = widget.allBooks.sublist(39);

  final booksToShow = _selectedTestamentIndex == 0 ? oldTestament : newTestament;
  final offset = _selectedTestamentIndex == 0 ? 0 : 39;

  return SingleChildScrollView(
    padding: const EdgeInsets.all(8),
    child: isTablet
        ? Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(booksToShow.length, (index) {
              final book = booksToShow[index];
              final actualIndex = index + offset;
              final isSelected = actualIndex == selectedBookIndex - 1;
              return _buildBookTile(book, actualIndex, isSelected, isDark, isTablet);
            }),
          )
        : Column(
            children: List.generate(booksToShow.length, (index) {
              final book = booksToShow[index];
              final actualIndex = index + offset;
              final isSelected = actualIndex == selectedBookIndex - 1;
              return _buildBookTile(book, actualIndex, isSelected, isDark, isTablet);
            }),
          ),
  );
}



Widget _buildBookTile(
  String book,
  int index,
  bool isSelected,
  bool isDark, 
  bool isTablet, 
) {
  final isSelectedAndDark = isSelected && isDark;
  final isSelectedAndLight = isSelected && !isDark;

  // Function to determine text color based on selection and theme
  Color? getTextColor() {
    if (isSelectedAndDark) return Colors.black;
    if (isSelectedAndLight) return Colors.white;
    return Theme.of(context).textTheme.bodyLarge?.color; // Default text color from theme
  }

  // Function to determine background color
  Color getBackgroundColor() {
    if (isSelectedAndDark) return yellowColor;
    if (isSelectedAndLight) return primaryColor;
    return Colors.transparent; // Default for non-selected
  }

  // Function to determine border color
  Color getBorderColor() {
    if (isSelectedAndDark) return yellowColor;
    if (isSelectedAndLight) return primaryColor;
    return groupBookByColors(index); // Your existing color logic
  }

  return InkWell(
    onTap: () => _onBookSelected(index), 
    child:  isTablet
        ? Container(
            width: 70, 
            height: 70,
            decoration: BoxDecoration(
              color: getBackgroundColor(),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: getBorderColor(),
              ),
            ),
            child: Center(
              child: Text(
                book.replaceAll(' ', '').substring(0, 3).toUpperCase(), // Always abbreviate for tablet grid
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: getTextColor(),
                ),
              ),
            ),
          )
        : Container( 
            margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0), // Spacing between list items
            decoration: BoxDecoration(
              color: getBackgroundColor(),
              borderRadius: BorderRadius.circular(8),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.3),
                        spreadRadius: 1,
                        blurRadius: 3,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      book,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 18, 
                        color: getTextColor(),
                      ),
                    ),
                  ),
                 
                  if (isSelected)
                    Icon(
                      Icons.check, 
                      color: getTextColor(),
                      size: 20,
                    ),
                ],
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
       _loadVerses(selectedBookIndex, selectedChapter);
      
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
