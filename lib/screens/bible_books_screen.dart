import 'package:believers_book/constants/book_color.dart';
import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/group_book_colors.dart';
import 'package:believers_book/screens/bible_verses_screen.dart';
import 'package:flutter/material.dart';
import '../db/bible_db.dart';
import '../constants/bible_books.dart';

class BibleBooksScreen extends StatefulWidget {
  final Function(String book, int index) onBookSelected;

  const BibleBooksScreen({
    super.key,
    required this.onBookSelected,
  });

  @override
  State<BibleBooksScreen> createState() => _BibleBooksScreenState();
}

class _BibleBooksScreenState extends State<BibleBooksScreen> {
  List<String> _allBooks = [];
  List<String> _visibleBooks = [];
  List<Map<String, dynamic>> _searchResults = [];
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _testamentFilter = 'All';
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _loadBooks() async {
    final books = await BibleDB.getBooks();
    setState(() {
      _allBooks = books;
      _applyFilter();
    });
  }

  void _applyFilter() {
    setState(() {
      switch (_testamentFilter) {
        case 'Old':
          _visibleBooks = _allBooks.sublist(0, 39);
          break;
        case 'New':
          _visibleBooks = _allBooks.sublist(39);
          break;
        case 'All':
        default:
          _visibleBooks = _allBooks;
          break;
      }
      // Don't clear search results or search controller when switching tabs
      // Instead, re-perform the search with the current query if there's text
      if (_searchController.text.isNotEmpty) {
        _performSearch(_searchController.text);
      } else {
        _searchResults = [];
        _isSearching = false;
      }
    });
  }

  void _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    int startBook, endBook;
    switch (_testamentFilter) {
      case 'Old':
        startBook = 1;
        endBook = 39;
        break;
      case 'New':
        startBook = 40;
        endBook = 66;
        break;
      case 'All':
      default:
        startBook = 1;
        endBook = 66;
        break;
    }

    final results = await BibleDB.searchVerses(
      keyword: query,
      startBook: startBook,
      endBook: endBook,
    );

    setState(() {
      _searchResults = results;
      _isSearching = true;
    });
  }

  bool _isTablet(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    return shortestSide >= 600;
  }

  int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth >= 1200) return 10;
    if (screenWidth >= 800) return 8;
    if (screenWidth >= 600) return 6;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTablet = _isTablet(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("KJV Bible"),
        backgroundColor:
            Theme.of(context).appBarTheme.backgroundColor ?? lightPrimaryColor,
        iconTheme: Theme.of(context).appBarTheme.iconTheme ??
            const IconThemeData(color: Colors.white),
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle ??
            const TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: GestureDetector(
        // Dismiss keyboard when tapping outside
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Column(
          children: [
            const SizedBox(height: 12),
            // Testament Filter Tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ToggleButtons(
                  isSelected: [
                    _testamentFilter == 'All',
                    _testamentFilter == 'Old',
                    _testamentFilter == 'New'
                  ],
                  onPressed: (index) {
                    // Dismiss keyboard when switching tabs
                    FocusScope.of(context).unfocus();
                    
                    switch (index) {
                      case 0:
                        _testamentFilter = 'All';
                        break;
                      case 1:
                        _testamentFilter = 'Old';
                        break;
                      case 2:
                        _testamentFilter = 'New';
                        break;
                    }
                    _applyFilter();
                  },
                  borderRadius: BorderRadius.circular(12),
                  selectedColor: Colors.white,
                  fillColor: isDark ? const Color.fromARGB(255, 194, 145, 0) : primaryColor,
                  color: isDark ? Colors.white : primaryColor,
                  children: const [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text("All"),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text("Old Testament"),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text("New Testament"),
                    ),
                  ],
                ),
              ),
            ),
            
            // Search Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                onChanged: _performSearch,
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  hintText: _testamentFilter == 'All' 
                      ? 'Search in entire Bible...' 
                      : 'Search in $_testamentFilter Testament...',
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchResults = [];
                              _isSearching = false;
                            });
                            // Dismiss keyboard when clearing search
                            FocusScope.of(context).unfocus();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: isDark ? Colors.grey[850] : Colors.grey[200],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // Search Results Count
            if (_isSearching && _searchController.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _searchResults.isEmpty 
                          ? 'No matches found'
                          : '${_searchResults.length} ${_searchResults.length == 1 ? 'match' : 'matches'} found',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

            // Main Content
           Expanded(
  child: _isSearching ? _buildSearchResults() : (isTablet ? _buildSplitBookColumns() : _buildBookList(isTablet)),
),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitBookColumns() {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Old Testament Column (First 33 books)
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                "Old Testament",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: 39,
                itemBuilder: (context, index) {
                  final book = _allBooks[index];
                  return _buildBookItem(book, index);
                },
              ),
            ),
          ],
        ),
      ),
      // New Testament Column (Last 27 books)
      const SizedBox(width: 10), // Space between columns
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                "New Testament",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: 27,
                itemBuilder: (context, index) {
                  final book = _allBooks[39 + index];
                  return _buildBookItem(book, 39 + index);
                },
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

Widget _buildBookItem(String book, int index) {
  final color = groupBookByColors(index); // your custom coloring logic

  return Container(
    decoration: BoxDecoration(
      color: Colors.transparent,
      border: Border.all(color: color),
      borderRadius: BorderRadius.circular(20),
    ),
    child: InkWell(
      onTap: () {
        FocusScope.of(context).unfocus();
        widget.onBookSelected(book, index + 1);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: color,
              child: Text(
                "${index + 1}",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                book.replaceAll(' ', '').substring(0, 3).toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildBookList(bool isTablet) {
    if (isTablet) {
      return _buildBookGrid();
    } else {
      return _buildBookListView();
    }
  }

  Widget _buildBookListView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _visibleBooks.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final book = _visibleBooks[index];
        final bookIndex = _allBooks.indexOf(book);
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: lightPrimaryColor,
            child: Text(
              (bookIndex + 1).toString(),
              style: TextStyle(color: Colors.black),
            ),
          ),
          title: Text(book),
          onTap: () {
            // Dismiss keyboard when selecting a book
            FocusScope.of(context).unfocus();
            widget.onBookSelected(book, bookIndex + 1);
          },
        );
      },
    );
  }

  Widget _buildBookGrid() {
    final crossAxisCount = _getCrossAxisCount(context);
    
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: 3.5,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _visibleBooks.length,
      itemBuilder: (context, index) {
        final book = _visibleBooks[index];
        final bookIndex = _allBooks.indexOf(book);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        
        return Container(
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: groupBookByColors(bookIndex),
              width: 1,
            ),
          ),
          
          child: InkWell(
            onTap: () {
              // Dismiss keyboard when selecting a book
              FocusScope.of(context).unfocus();
              widget.onBookSelected(book, bookIndex + 1);
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: groupBookByColors(bookIndex),
                    radius: 16,
                    child: Text(
                      (bookIndex + 1).toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      book.replaceAll(' ', '').substring(0, 3).toUpperCase(),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: groupBookByColors(bookIndex),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchResults() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              "No verses found.",
              style: TextStyle(
                fontSize: 16,
                color: const Color.fromARGB(255, 117, 117, 117),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Try different search terms",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final verse = _searchResults[index];
        final bookIndex = verse['book'] as int;
        final book = _allBooks[bookIndex - 1];
        final chapter = verse['chapter'];
        final verseNumber = verse['verse'];

        return Card(
          color: isDark ? Color.fromARGB(255, 37, 37, 37) : const Color.fromARGB(255, 233, 233, 233),
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(
              "$book $chapter:$verseNumber",
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                verse['text'],
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            onTap: () {
              FocusScope.of(context).unfocus();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BibleVersesScreen(
                    book: book,
                    bookIndex: bookIndex,
                    chapter: chapter,
                    initialVerse: verseNumber,
                    onBack: Navigator.of(context).pop,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}