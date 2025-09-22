import 'package:believers_book/constants/book_color.dart';
import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/group_book_colors.dart';
import 'package:believers_book/screens/bible_verses_screen.dart';
import 'package:believers_book/widgets/profile_avatar_widget.dart';
import 'package:flutter/material.dart';
import '../db/bible_db.dart';
import '../constants/bible_books.dart'; // Ensure this is correctly imported if used elsewhere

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
  bool _isExactPhraseSearch = false; // New variable to track search mode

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
      // Re-perform the search with the current query if there's text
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

    setState(() {
      _isSearching = true;
    });

    final results = await BibleDB.searchVerses(
      keyword: query,
      startBook: startBook,
      endBook: endBook,
      exactPhrase: _isExactPhraseSearch, // Pass the search mode
    );

    setState(() {
      _searchResults = results;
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

 
  String _cleanTextForSearch(String text) {
    return text.replaceAll(RegExp(r'[^\w\s]'), '').toLowerCase();
  }

  int _mapCleanedIndexToOriginal(String original, int cleanedIndex) {
    int originalIndex = 0;
    int currentCleanedCharCount = 0;

    for (int i = 0; i < original.length; i++) {
      if (RegExp(r'[\w\s]').hasMatch(original[i])) {
        if (currentCleanedCharCount == cleanedIndex) {
          return i; // Found the corresponding original index
        }
        currentCleanedCharCount++;
      }
    }
    return original.length;
  }

  
  TextSpan _buildHighlightedText(String fullText, String? query, bool isDark) {
    if (query == null || query.isEmpty) {
      return TextSpan(text: fullText); // No query, no highlight
    }

    if (_isExactPhraseSearch) {
      // For exact phrase search, highlight the entire phrase
      final cleanedQuery = _cleanTextForSearch(query);
      final cleanedText = _cleanTextForSearch(fullText);
      
      if (cleanedQuery.isEmpty) {
        return TextSpan(text: fullText, style: TextStyle(color: isDark ? Colors.white : Colors.black, fontFamily: 'Merriweather'));
      }

      final matchIndex = cleanedText.indexOf(cleanedQuery);
      if (matchIndex == -1) {
        return TextSpan(text: fullText, style: TextStyle(color: isDark ? Colors.white : Colors.black, fontFamily: 'Merriweather'));
      }

      // Map cleaned indices back to original
      final originalStartIndex = _mapCleanedIndexToOriginal(fullText, matchIndex);
      final originalEndIndex = _mapCleanedIndexToOriginal(fullText, matchIndex + cleanedQuery.length);

      return TextSpan(
        children: [
          if (originalStartIndex > 0)
            TextSpan(
              text: fullText.substring(0, originalStartIndex),
              style: TextStyle(color: isDark ? Colors.white : Colors.black, fontFamily: 'Merriweather'),
            ),
          TextSpan(
            text: fullText.substring(originalStartIndex, originalEndIndex),
            style: TextStyle(
              backgroundColor: isDark ? Colors.yellow[700] : Colors.yellow[300],
              color: Colors.black,
              fontFamily: 'Merriweather',
            ),
          ),
          if (originalEndIndex < fullText.length)
            TextSpan(
              text: fullText.substring(originalEndIndex),
              style: TextStyle(color: isDark ? Colors.white : Colors.black, fontFamily: 'Merriweather'),
            ),
        ],
      );
    }

    // Original highlighting logic for word-by-word search
    final cleanedQueryWords = _cleanTextForSearch(query)
        .split(' ')
        .where((s) => s.isNotEmpty)
        .toSet(); // Use a Set for faster lookup

    if (cleanedQueryWords.isEmpty) {
      return TextSpan(text: fullText, style: TextStyle(color: isDark ? Colors.white : Colors.black, fontFamily: 'Merriweather'));
    }

    final List<TextSpan> spans = [];
    final List<String> parts = [];
    fullText.splitMapJoin(
      RegExp(r'(\s+)|([^a-zA-Z0-9]+)'), 
      onMatch: (m) {
        if (m.group(0)!.isNotEmpty) {
          parts.add(m.group(0)!);
        }
        return '';
      },
      onNonMatch: (nm) {
        if (nm.isNotEmpty) {
          parts.add(nm); 
        }
        return ''; 
      },
    );

    for (String originalPart in parts) {
      String cleanedPart = _cleanTextForSearch(originalPart); // Cleaned version for matching

     
      List<TextSpan> partSpans = [];
      int currentOriginalOffset = 0; 

      
      List<Map<String, int>> matchesInPart = []; // { 'start': index, 'end': index, 'queryWord': 'word' }
      for (final queryWord in cleanedQueryWords) {
        int searchStartIndex = 0;
        while (searchStartIndex < cleanedPart.length) {
          final int matchIndexInCleaned = cleanedPart.indexOf(queryWord, searchStartIndex);
          if (matchIndexInCleaned != -1) {
            matchesInPart.add({
              'start': matchIndexInCleaned,
              'end': matchIndexInCleaned + queryWord.length,
            });
            searchStartIndex = matchIndexInCleaned + queryWord.length; // Continue searching after this match
          } else {
            break; // No more occurrences of this queryWord in the cleanedPart
          }
        }
      }

      matchesInPart.sort((a, b) => (a['start']! as int).compareTo(b['start']! as int));
      int lastProcessedCleanedIndex = 0;

      for (final match in matchesInPart) {
        final int cleanedMatchStart = match['start']! as int;
        final int cleanedMatchEnd = match['end']! as int;

       
        if (cleanedMatchStart < lastProcessedCleanedIndex) {
          continue;
        }

        
        if (cleanedMatchStart > lastProcessedCleanedIndex) {
          int originalStart = _mapCleanedIndexToOriginal(originalPart, lastProcessedCleanedIndex);
          int originalEnd = _mapCleanedIndexToOriginal(originalPart, cleanedMatchStart);
          if (originalEnd > originalStart) {
             partSpans.add(TextSpan(text: originalPart.substring(originalStart, originalEnd), style: TextStyle(color: isDark ? Colors.white : Colors.black, fontFamily: 'Merriweather')));
          }
        }

        
        int originalMatchStart = _mapCleanedIndexToOriginal(originalPart, cleanedMatchStart);
        int originalMatchEnd = _mapCleanedIndexToOriginal(originalPart, cleanedMatchEnd);
        if (originalMatchEnd > originalMatchStart) {
          partSpans.add(
            TextSpan(
              text: originalPart.substring(originalMatchStart, originalMatchEnd),
              style: TextStyle(
                backgroundColor: isDark ? Colors.yellow[700] : Colors.yellow[300],
                color: Colors.black, // Ensure text is visible on highlight
              ),
            ),
          );
        }
        lastProcessedCleanedIndex = cleanedMatchEnd; // Update the last processed index in the cleaned string
      }

      // Add any remaining non-highlighted text after the last match in this `cleanedPart`
      if (lastProcessedCleanedIndex < cleanedPart.length) {
        int originalStart = _mapCleanedIndexToOriginal(originalPart, lastProcessedCleanedIndex);
        if (originalStart < originalPart.length) {
           partSpans.add(TextSpan(text: originalPart.substring(originalStart)));
        }
      }

     
      if (partSpans.isEmpty && originalPart.isNotEmpty) {
        spans.add(TextSpan(text: originalPart, style: TextStyle(color: isDark ? Colors.white : Colors.black, fontFamily: 'Merriweather')));
      } else {
        spans.addAll(partSpans);
      }
    }

    return TextSpan(children: spans, style: TextStyle(color: isDark ? Colors.white : Colors.black, fontFamily: 'Merriweather'));
  }
  

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTablet = _isTablet(context);

    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      appBar: AppBar(
        title: const Text("KJV Bible"),
        backgroundColor:
            Theme.of(context).appBarTheme.backgroundColor ?? lightPrimaryColor,
        iconTheme: Theme.of(context).appBarTheme.iconTheme ??
            const IconThemeData(color: Colors.white),
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle ??
            const TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                actions: [
                  ProfileAvatar(),
                ],
      ),
      body: GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Column(
          children: [
            const SizedBox(height: 12),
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
                    FocusScope.of(context).unfocus();
                    switch (index) {
                      case 0: _testamentFilter = 'All'; break;
                      case 1: _testamentFilter = 'Old'; break;
                      case 2: _testamentFilter = 'New'; break;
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

            // Search Mode Toggle Icons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _isExactPhraseSearch = false;
                      });
                      if (_searchController.text.isNotEmpty) {
                        _performSearch(_searchController.text);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: !_isExactPhraseSearch 
                            ? (isDark ? primaryColor : primaryColor)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? Colors.grey[600]! : Colors.grey[400]!,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shuffle,
                            size: 18,
                            color: !_isExactPhraseSearch 
                                ? Colors.white 
                                : (isDark ? Colors.grey[300] : Colors.grey[600]),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'All Words',
                            style: TextStyle(
                              color: !_isExactPhraseSearch 
                                  ? Colors.white 
                                  : (isDark ? Colors.grey[300] : Colors.grey[600]),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _isExactPhraseSearch = true;
                      });
                      if (_searchController.text.isNotEmpty) {
                        _performSearch(_searchController.text);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: _isExactPhraseSearch 
                            ? (isDark ? primaryColor : primaryColor)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? Colors.grey[600]! : Colors.grey[400]!,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.format_quote,
                            size: 18,
                            color: _isExactPhraseSearch 
                                ? Colors.white 
                                : (isDark ? Colors.grey[300] : Colors.grey[600]),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Exact Phrase',
                            style: TextStyle(
                              color: _isExactPhraseSearch 
                                  ? Colors.white 
                                  : (isDark ? Colors.grey[300] : Colors.grey[600]),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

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
                    const Spacer(),
                    Text(
                      _isExactPhraseSearch ? 'Exact phrase search' : 'Any words search',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),

            Expanded(
              child: _isSearching ? _buildSearchResults() : (isTablet ? _buildSplitBookColumns() : _buildBookList(isTablet)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitBookColumns() {
    final crossAxisCount = _getCrossAxisCount(context);
    final axisCount = crossAxisCount - 4;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: (axisCount <=2) ? 3 : crossAxisCount - 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: 39,
                  itemBuilder: (context, index) {
                    final book = _allBooks[index];
                    return _buildBookItem(book, index, axisCount);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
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
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:  (axisCount <=2) ? 3 : crossAxisCount - 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: 27,
                  itemBuilder: (context, index) {
                    final book = _allBooks[39 + index];
                    return _buildBookItem(book, 39 + index, axisCount);
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBookItem(String book, int index, int axisCount) {
    final color = groupBookByColors(index);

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
              (axisCount <=2 ) ? SizedBox() : CircleAvatar(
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
                  (axisCount <=2 ) ? book : book.replaceAll(' ', '').substring(0, 3).toUpperCase(),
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
              style: const TextStyle(color: Colors.black),
            ),
          ),
          title: Text(book),
          onTap: () {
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
        final verseText = verse['text'] as String; // Get the raw verse text

        return Card(
          color: isDark ? const Color.fromARGB(255, 37, 37, 37) : const Color.fromARGB(255, 233, 233, 233),
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(
              "$book $chapter:$verseNumber",
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: RichText( // Use RichText for highlighting
                text: _buildHighlightedText(verseText, _searchController.text, isDark),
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