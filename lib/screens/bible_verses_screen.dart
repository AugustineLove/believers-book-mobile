import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/constants/main_scaffold.dart';
import 'package:believers_book/helpers/bible_verse_page.dart';
import 'package:believers_book/providers/font_provider.dart';
import 'package:believers_book/screens/saved_verses_screen.dart';
import 'package:believers_book/widgets/bible_nav_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../db/bible_db.dart';

class BibleVersesScreen extends StatefulWidget {
  final int bookIndex;
  final String book;
  final int chapter;
  final int? initialVerse;
  final VoidCallback onBack;

  const BibleVersesScreen({
    super.key,
    required this.bookIndex,
    required this.book,
    required this.chapter,
    this.initialVerse,
    required this.onBack,
  });

  @override
  State<BibleVersesScreen> createState() => _BibleVersesScreenState();
}

class _BibleVersesScreenState extends State<BibleVersesScreen> 
    with TickerProviderStateMixin {
  // State variables
  int currentChapter = 1;
  int currentBookIndex = 0;
  String currentBook = '';
  List<Map<String, dynamic>> _verses = [];
  Set<String> _bookmarked = <String>{};
  Map<String, Color> _highlightedColors = {};
  final ScrollController _scrollController = ScrollController();
  String? _highlightedVerse;
  final Map<int, GlobalKey> _verseKeys = {};
  
  // Bible navigation data
  List<String> _allBooks = [];
  List<int> _allChapters = [];
  
  // Zoom functionality
  double _fontSize = FontProvider().currentFontSize;
  double _verseNumberFontSize = 18.0;
  static const double _minFontSize = 12.0;
  static const double _maxFontSize = 32.0;
  static const double _fontSizeStep = 2.0;

  // Loading state
  bool _isLoading = true;
  bool _isInitialized = false;

  // Animation controllers
  late AnimationController _tabAnimationController;
  late Animation<double> _tabAnimation;

  // Multiple verse selection
  Set<String> _selectedVerses = {};
  bool _isSelecting = false;

  bool _isVisible = true;
  bool _showRequestedVerse = true;

  String myPopUpBook = "";
  int myPopUpChapter = 1;
  int myPopUpVerse = 1;

  final bibleVerseHelpers = new BibleVerseHelpers();
  late SharedPreferences _prefs;
Map<String, String> _verseNotes = {};

  //Auto scroll logic
  Timer? _scrollEndTimer;
bool _isAutoScrolling = false;
double _scrollSpeed = 20; // Pixels per second
Timer? _autoScrollTimer;
bool _showAutoScrollControls = false;
double _autoScrollSpeed = 1.0;
double _lastScrollPosition = 0.0;
bool _isUserScrolling = false;


  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    currentChapter = widget.chapter;
    currentBookIndex = widget.bookIndex;
    currentBook = widget.book;

    myPopUpBook = widget.book;
    myPopUpChapter = widget.chapter;
    myPopUpVerse = widget.initialVerse ?? 0;
    
    // Initialize animation controller
    _tabAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _tabAnimation = CurvedAnimation(
      parent: _tabAnimationController,
      curve: Curves.easeInOut,
    );

    _loadVerseNotes();
    
    _initializeData();
      }

  @override
  void dispose() {
  _scrollController.dispose();
  _autoScrollTimer?.cancel();
    _tabAnimationController.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

// Hide controls after a delay
void _hideControlsAfterDelay() {
  Timer(const Duration(seconds: 3), () {
    if (!_isAutoScrolling) {
      setState(() {
        _showAutoScrollControls = false;
        _isUserScrolling = false;
      });
    }
  });
}

// Modified toggle method
void _toggleAutoScroll() {
  setState(() {
    _isAutoScrolling = !_isAutoScrolling;
    _showAutoScrollControls = !_showAutoScrollControls;
    if (!_isAutoScrolling) {
      _isUserScrolling = false;
    }
  });
   
  if (_isAutoScrolling) {
    logger.d('Auto scrolling');
    _startAutoScroll();
  } else {
    logger.d('Trying to stop scrolling');
    _stopAutoScroll();
  }
}

// Start auto-scrolling
void _startAutoScroll() {
  setState(() {
    _isAutoScrolling = true;
    _showAutoScrollControls = true;
  });

  if(_isAutoScrolling){
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
    if (_scrollController.hasClients) {
      double newOffset = _scrollController.offset + _autoScrollSpeed;
      double maxScroll = _scrollController.position.maxScrollExtent;
      
      if (newOffset >= maxScroll) {
        // Reached end, stop auto-scrolling
        _stopAutoScroll();
        return;
      }
      
      _scrollController.animateTo(
        newOffset,
        duration: const Duration(milliseconds: 50),
        curve: Curves.linear,
      );
    }
  });
  }
}

// Stop auto-scrolling
void _stopAutoScroll() {
    setState(() {
      _isAutoScrolling = false;
      _showAutoScrollControls = false;
    });

    if(!_isAutoScrolling){
      _autoScrollTimer?.cancel();
  _autoScrollTimer = null;
  
    logger.d('stopping: $_isAutoScrolling');
  setState(() { // Keep controls visible for a moment after stopping
    if (_isUserScrolling) return;
setState(() {
  _showAutoScrollControls = false;
});

  });

    }
}

// Adjust auto-scroll speed
void _adjustScrollSpeed(double delta) {
  setState(() {
    _autoScrollSpeed = (_autoScrollSpeed + delta).clamp(0.5, 5.0);
  });
}

// Build the auto-scroll control popup
Widget _buildAutoScrollControls() {
  bool isDark = Theme.of(context).brightness == Brightness.dark;
  if (!_showAutoScrollControls) return const SizedBox.shrink();

  return Positioned(
    bottom: 20,
    left: 0,
    right: 0,
    child: Center(
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF252525) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Speed down
            IconButton(
              iconSize: 17,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => _adjustScrollSpeed(-0.5),
              icon: const Icon(Icons.remove),
              tooltip: 'Slower',
            ),

            const SizedBox(width: 8),

            // Speed indicator
            Text(
              '${_autoScrollSpeed.toStringAsFixed(1)}x',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),

            const SizedBox(width: 8),

            // Speed up
            IconButton(
              iconSize: 17,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => _adjustScrollSpeed(0.5),
              icon: const Icon(Icons.add),
              tooltip: 'Faster',
            ),
          ],
        ),
      ),
    ),
  );
}

  // Initialize all data sequentially
  Future<void> _initializeData() async {
    try {
      setState(() => _isLoading = true);
      
      // Initialize Hive boxes first
      await _initializeHiveBoxes();
      
      // Load Bible books and chapters
      await _loadBibleStructure();
      
      // Load saved font size
      await _loadSavedFontSize();
      
      // Load verses for current chapter
      await _loadVerses();
      
      // Load saved bookmarks and highlights
      await _loadSavedData();
      
      setState(() {
        _isInitialized = true;
        _isLoading = false;
      });
      
      // Scroll to initial verse if provided
      if (widget.initialVerse != null) {
        Future.delayed(Duration(seconds: 3), (){
          setState(() {
            _showRequestedVerse = false;
          });
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToInitialVerse(widget.initialVerse!);
        });
      }
    } catch (e) {
      print('Error initializing data: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadVerseNotes() async {
  _prefs = await SharedPreferences.getInstance();
  final rawNotes = _prefs.getString('verse_notes');
  if (rawNotes != null) {
    setState(() {
      _verseNotes = Map<String, String>.from(json.decode(rawNotes));
    });
  }
}

Future<void> _saveVerseNote(String note, String book, int chapter, String verseNum) async {
  final verseKey = '$book $chapter:$verseNum';
  setState(() {
    _verseNotes[verseKey] = note;
  });
  await _prefs.setString('verse_notes', json.encode(_verseNotes));
}

void _openNoteDialog(String verseNote, String verseText, String verseNum) {
  final existingNote = _verseNotes[verseNote] ?? '';
  final controller = TextEditingController(text: existingNote);

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text('Note for $verseNote'),
        content: TextField(
          controller: controller,
          maxLines: null,
          decoration: InputDecoration(
            hintText: 'Write your note here...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
  final note = controller.text.trim();
  Navigator.of(context).pop(); // Always close first
  if (note.isNotEmpty) {
    await _saveVerseNote(note, myPopUpBook, myPopUpChapter, verseNum);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Note saved successfully")),
    );
  }
},

            child: const Text('Save'),
          ),
        ],
      );
    },
  );
}

  // Load Bible structure (books and chapters)
  Future<void> _loadBibleStructure() async {
    try {
      _allBooks = await BibleDB.getBooks();
      _allChapters = await BibleDB.getChaptersByIndex(currentBookIndex);
    } catch (e) {
      print('Error loading Bible structure: $e');
      _allBooks = [];
      _allChapters = [];
    }
  }

  // Initialize Hive boxes
  Future<void> _initializeHiveBoxes() async {
    try {
      if (!Hive.isBoxOpen('bibleSettings')) {
        await Hive.openBox('bibleSettings');
      }
      if (!Hive.isBoxOpen('bibleHighlights')) {
        await Hive.openBox('bibleHighlights');
      }
      if (!Hive.isBoxOpen('bibleBookmarks')) {
        await Hive.openBox('bibleBookmarks');
      }
    } catch (e) {
      print('Error initializing Hive boxes: $e');
    }
  }

  // Load saved font size
  Future<void> _loadSavedFontSize() async {
    try {
      final box = Hive.box('bibleSettings');
      final savedFontSize = box.get('fontSize', defaultValue: 18.0);
      setState(() {
        _fontSize = savedFontSize.toDouble();
        _verseNumberFontSize = _fontSize;
      });
    } catch (e) {
      print('Error loading font size: $e');
      setState(() {
        _fontSize = 18.0;
        _verseNumberFontSize = 18.0;
      });
    }
  }

  // Save font size
  Future<void> _saveFontSize() async {
    try {
      final box = Hive.box('bibleSettings');
      await box.put('fontSize', _fontSize);
    } catch (e) {
      print('Error saving font size: $e');
    }
  }

  // Load verses for current chapter
  Future<void> _loadVerses() async {
    try {
      final data = await BibleDB.getVersesByIndex(currentBookIndex, currentChapter);
      setState(() {
        _verses = data;
        // Clear verse keys when loading new verses
        _verseKeys.clear();
        // Pre-create keys for all verses
        for (var verse in _verses) {
          _verseKeys[verse['verse']] = GlobalKey();
        }
      });
    } catch (e) {
      print('Error loading verses: $e');
      setState(() {
        _verses = [];
      });
    }
  }

  // Load saved bookmarks and highlights
  Future<void> _loadSavedData() async {
    try {
      final highlightBox = Hive.box('bibleHighlights');
      final bookmarkBox = Hive.box('bibleBookmarks');
      final chapterKey = "$currentBookIndex-$currentChapter";

      setState(() {
        // Load bookmarks
        _bookmarked = (bookmarkBox.get(chapterKey, defaultValue: []) as List)
            .map((e) => e.toString())
            .toSet();

        // Load highlights
        final raw = highlightBox.get(chapterKey);
        if (raw is Map) {
          _highlightedColors = {};
          raw.forEach((key, hex) {
            try {
              _highlightedColors[key] = Color(int.parse(hex));
            } catch (e) {
              print('Error parsing highlight color: $e');
            }
          });
        } else {
          _highlightedColors = {};
        }
      });
    } catch (e) {
      print('Error loading saved data: $e');
      setState(() {
        _bookmarked = <String>{};
        _highlightedColors = {};
      });
    }
  }

  void _showBibleNavigationPopup() {
  final isTablet = MediaQuery.of(context).size.shortestSide >= 600;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  if (isTablet) {
    // Show as dialog on tablet
    showDialog(
      context: context,
      builder: (context) => BibleNavigationDialog(
        currentBookIndex: currentBookIndex,
        currentChapter: currentChapter,
        allBooks: _allBooks,
        onNavigate: (bookIndex, book, chapter, verse) async {
          
          await _navigateToPassage(bookIndex, book, chapter, verse);
        },
      ),
    );
  }  else {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? darkScaffold : Colors.white,
      builder: (context) {
        return DraggableScrollableSheet(
          expand: true,
          initialChildSize: 1.0,
          maxChildSize: 1.0,
          minChildSize: 1.0,
          builder: (_, controller) {
            return Container(
              child: BibleNavigationDialog(
                currentBookIndex: currentBookIndex,
                currentChapter: currentChapter,
                allBooks: _allBooks,
                onNavigate: (bookIndex, book, chapter, verse) async {
                  await _navigateToPassage(bookIndex, book, chapter, verse);
                },
              ),
            );
          },
  );});}
}


  // Navigate to a specific passage
  Future<void> _navigateToPassage(int bookIndex, String book, int chapter, int? verse) async {
    setState(() {
      currentBookIndex = bookIndex;
      currentBook = book;
      currentChapter = chapter;
      _verseKeys.clear();
      _highlightedVerse = null;
      _isLoading = true;
      _showRequestedVerse = true;
      _selectedVerses.clear();
      _isSelecting = false;
      myPopUpBook = book;
      myPopUpChapter = chapter;
      myPopUpVerse = verse ?? 0;
    });

    try {
      // Load chapters for the new book
      _allChapters = await BibleDB.getChaptersByIndex(bookIndex);
      
      // Load verses for the new chapter
      await _loadVerses();
      await _loadSavedData();
      
      setState(() => _isLoading = false);
      
      // Scroll to specific verse if provided
      if (verse != null) {
        Future.delayed(Duration(seconds: 3), () {
          setState(() {
            _showRequestedVerse = false;
          });
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToInitialVerse(verse);
        });
      }
    } catch (e) {
      print('Error navigating to passage: $e');
      setState(() => _isLoading = false);
    }
  }

  // Zoom controls
  void _zoomIn() {
    if (_fontSize < _maxFontSize) {
      setState(() {
        _fontSize += _fontSizeStep;
        _verseNumberFontSize = _fontSize;
      });
      FontProvider().increaseFontSize();
      _saveFontSize();
      _showZoomFeedback("Zoomed In");
    }
  }

  void _zoomOut() {
    if (_fontSize > _minFontSize) {
      setState(() {
        _fontSize -= _fontSizeStep;
        _verseNumberFontSize = _fontSize;
      });
      FontProvider().decreaseFontSize();
      _saveFontSize();
      _showZoomFeedback("Zoomed Out");
    }
  }

  void _resetZoom() {
    setState(() {
      _fontSize = 18.0;
      _verseNumberFontSize = 18.0;
    });
    _saveFontSize();
    _showZoomFeedback("Reset to Default");
  }

  void _showZoomFeedback(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("$message (${_fontSize.toInt()}pt)"),
          duration: const Duration(milliseconds: 1000),
          backgroundColor: lightPrimaryColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // IMPROVED SCROLLING: Enhanced scroll to initial verse with perfect positioning
  Future<void> _scrollToInitialVerse(int verseNumber) async {
    if (!_isInitialized || _verses.isEmpty) return;

    try {
      final index = _verses.indexWhere((v) => v['verse'] == verseNumber);
      if (index == -1) {
        print("Verse $verseNumber not found in current chapter");
        return;
      }

      // Wait for the layout to complete
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Use multiple attempts to ensure perfect positioning
      await _scrollToVerseWithPerfectPositioning(index, verseNumber);
    } catch (e) {
      print("Error scrolling to verse: $e");
    }
  }

  Future<void> _scrollToVerseWithPerfectPositioning(int index, int verseNumber) async {
    if (!_scrollController.hasClients) return;

    try {
      // Method 1: Try using GlobalKey first
      final verseKey = _verseKeys[verseNumber];
      if (verseKey?.currentContext != null) {
        final RenderBox renderBox = verseKey!.currentContext!.findRenderObject() as RenderBox;
        final position = renderBox.localToGlobal(Offset.zero);
        final screenHeight = MediaQuery.of(context).size.height;
        final appBarHeight = 100.0; // Your custom app bar height
        
        // Calculate optimal position (show verse at 25% from top)
        final targetPosition = position.dy - (screenHeight * 0.25) - appBarHeight;
        final currentScrollOffset = _scrollController.offset;
        final newScrollOffset = currentScrollOffset + targetPosition;
        
        final maxScroll = _scrollController.position.maxScrollExtent;
        final clampedOffset = newScrollOffset.clamp(0.0, maxScroll);
        
        await _scrollController.animateTo(
          clampedOffset,
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeInOutCubic,
        );
        
        // Wait and verify position
        await Future.delayed(const Duration(milliseconds: 100));
        await _verifyAndAdjustPosition(verseNumber);
      } else {
        // Method 2: Fallback to calculated position
        await _scrollUsingCalculatedPosition(index, verseNumber);
      }

      // Add temporary highlight
      _addTemporaryHighlight(verseNumber);
    } catch (e) {
      print("Error in scroll animation: $e");
      // Final fallback
      await _scrollUsingCalculatedPosition(index, verseNumber);
    }
  }

  Future<void> _scrollUsingCalculatedPosition(int index, int verseNumber) async {
    double targetOffset = _calculatePreciseVerseOffset(index);
    final screenHeight = MediaQuery.of(context).size.height;
    final appBarHeight = 100.0;
    final availableHeight = screenHeight - appBarHeight;
    
    // Position verse at 25% from top
    final optimalOffset = targetOffset - (availableHeight * 0.25);
    final maxScroll = _scrollController.position.maxScrollExtent;
    final clampedOffset = optimalOffset.clamp(0.0, maxScroll);

    await _scrollController.animateTo(
      clampedOffset,
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeInOutCubic,
    );
    
    // Wait and verify position
    await Future.delayed(const Duration(milliseconds: 100));
    await _verifyAndAdjustPosition(verseNumber);
  }

  Future<void> _verifyAndAdjustPosition(int verseNumber) async {
    final verseKey = _verseKeys[verseNumber];
    if (verseKey?.currentContext == null) return;

    try {
      final RenderBox renderBox = verseKey!.currentContext!.findRenderObject() as RenderBox;
      final position = renderBox.localToGlobal(Offset.zero);
      final screenHeight = MediaQuery.of(context).size.height;
      final appBarHeight = 100.0;
      
      // Check if verse is in the optimal position (between 20% and 40% from top)
      final relativePosition = (position.dy - appBarHeight) / (screenHeight - appBarHeight);
      
      if (relativePosition < 0.2 || relativePosition > 0.4) {
        // Adjust position
        final targetScreenPosition = appBarHeight + (screenHeight - appBarHeight) * 0.25;
        final adjustment = targetScreenPosition - position.dy;
        final newOffset = _scrollController.offset - adjustment;
        final maxScroll = _scrollController.position.maxScrollExtent;
        final clampedOffset = newOffset.clamp(0.0, maxScroll);
        
        await _scrollController.animateTo(
          clampedOffset,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    } catch (e) {
      print("Error verifying position: $e");
    }
  }

  double _calculatePreciseVerseOffset(int targetIndex) {
    double totalHeight = 160.0; // Initial padding
    
    for (int i = 0; i < targetIndex && i < _verses.length; i++) {
      totalHeight += _calculateAccurateVerseHeight(i);
    }
    
    return totalHeight;
  }

  double _calculateAccurateVerseHeight(int index) {
    if (index >= _verses.length) return 85.0;
    
    final verse = _verses[index];
    final text = verse['text'] as String? ?? '';
    
    // More accurate height calculation
    const double containerPadding = 24.0; // vertical padding
    const double marginBottom = 8.0;
    const double baseHeight = 16.0; // Row spacing
    
    // Calculate text height more precisely
    final textPainter = TextPainter(
      text: TextSpan(
        text: text.replaceAll(RegExp(r'[‹›]'), ''), // Remove red letter tags
        style: TextStyle(
          fontFamily: 'Merriweather',
          fontSize: _fontSize,
          height: 1.6,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: null,
    );
    
    // Get screen width and account for padding and verse number
    final screenWidth = MediaQuery.of(context).size.width;
    final availableWidth = screenWidth - 32.0 - 60.0; // padding + verse number space
    
    textPainter.layout(maxWidth: availableWidth);
    final textHeight = textPainter.height;
    
    return baseHeight + containerPadding + textHeight + marginBottom;
  }

  void _addTemporaryHighlight(int verseNumber) {
    if (mounted) {
      setState(() => _highlightedVerse = verseNumber.toString());
      
      Future.delayed(const Duration(milliseconds: 2500), () {
        if (mounted) {
          setState(() => _highlightedVerse = null);
        }
      });
    }
  }

  // Chapter navigation
  Future<void> _goToChapter(int newChapter) async {
    setState(() {
      currentChapter = newChapter;
      _verseKeys.clear();
      _highlightedVerse = null;
      _isLoading = true;
      _selectedVerses.clear();
      _isSelecting = false;
    });

    try {
      await _loadVerses();
      await _loadSavedData();
    } catch (e) {
      print('Error changing chapter: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleBookmark(int verseNumber) async {
    try {
      final chapterKey = "$currentBookIndex-$currentChapter";
      final box = Hive.box('bibleBookmarks');
      final verseKey = verseNumber.toString();

      setState(() {
        if (_bookmarked.contains(verseKey)) {
          _bookmarked.remove(verseKey);
        } else {
          _bookmarked.add(verseKey);
        }
      });
      
      await box.put(chapterKey, _bookmarked.toList());
    } catch (e) {
      print('Error toggling bookmark: $e');
    }
  }

  // Highlight functionality
  Future<void> _setHighlight(int verseNumber, Color color) async {
    try {
      final chapterKey = "$currentBookIndex-$currentChapter";
      final verseKey = verseNumber.toString();
      final box = Hive.box('bibleHighlights');

      setState(() {
        _highlightedColors[verseKey] = color;
      });
      
      await box.put(chapterKey, {
        ..._highlightedColors.map((k, v) => MapEntry(k, v.value.toString()))
      });
    } catch (e) {
      print('Error setting highlight: $e');
    }
  }

  Future<void> _removeHighlight(int verseNumber) async {
    try {
      final chapterKey = "$currentBookIndex-$currentChapter";
      final verseKey = verseNumber.toString();
      final box = Hive.box('bibleHighlights');

      setState(() {
        _highlightedColors.remove(verseKey);
      });
      
      await box.put(chapterKey, {
        ..._highlightedColors.map((k, v) => MapEntry(k, v.value.toString()))
      });
    } catch (e) {
      print('Error removing highlight: $e');
    }
  }

  void _pickHighlightColor(BuildContext context, int verseNumber) {
    Color selectedColor = Colors.yellow;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Choose Highlight Color'),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: selectedColor,
              onColorChanged: (color) {
                selectedColor = color;
              },
              showLabel: false,
              pickerAreaHeightPercent: 0.8,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _setHighlight(verseNumber, selectedColor);
              },
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );
  }

  // Verse menu for single verse
  void _showVerseMenu(BuildContext context, Offset position, int verseNumber) {
    final verseKey = verseNumber.toString();
    final verse = _verses.firstWhere((v) => v['verse'] == verseNumber);
      final verseText = verse['text'] as String;
      final noteKey = '$myPopUpBook $myPopUpChapter:$verseNumber';
      logger.d("Note key: $noteKey");

    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(position.dx, position.dy, position.dx, position.dy),
      items: [
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.copy, size: 20),
              SizedBox(width: 8),
              Text('Copy'),
            ],
          ),
          onTap: () => Future.delayed(Duration.zero, () => _copyVerse(verseNumber)),
        ),
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.note_add, size: 20),
              SizedBox(width: 8),
              Text('Note'),
            ],
          ),
          onTap: () => Future.delayed(Duration.zero, () => _openNoteDialog(noteKey, verseText, verseNumber.toString())),
        ),
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.bookmark, size: 20),
              SizedBox(width: 8),
              Text('Bookmark'),
            ],
          ),
          onTap: () => Future.delayed(Duration.zero, () => _toggleBookmark(verseNumber)),
        ),
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.highlight, size: 20),
              SizedBox(width: 8),
              Text('Highlight'),
            ],
          ),
          onTap: () => Future.delayed(Duration.zero, () => _pickHighlightColor(context, verseNumber)),
        ),
        if (_highlightedColors.containsKey(verseKey))
          PopupMenuItem(
            child: const Row(
              children: [
                Icon(Icons.highlight_off, size: 20),
                SizedBox(width: 8),
                Text('Remove Highlight'),
              ],
            ),
            onTap: () => Future.delayed(Duration.zero, () => _removeHighlight(verseNumber)),
          ),
      ],
    );
  }

  void _copyVerse(int verseNumber) {
    try {
      final verse = _verses.firstWhere((v) => v['verse'] == verseNumber);
      final reference = "$currentBook $currentChapter:$verseNumber";
      final verseText = verse['text'] as String;
      final cleanText = verseText.replaceAll(RegExp(r'<.*?>'), '');
      final fullText = "$reference\n$cleanText";
      
      Clipboard.setData(ClipboardData(text: fullText));
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Copied $currentBook $currentChapter:$verseNumber"),
            backgroundColor: lightPrimaryColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      print('Error copying verse: $e');
    }
  }

  // Text parsing
  Color? _getHighlightColor(String verseKey) {
    return _highlightedColors[verseKey];
  }

  bool _containsTags(String input) {
    return input.contains('‹') && input.contains('›');
  }



// Replace the existing text selection related code with this improved implementation

// Add these variables to your class (replace existing ones)
bool _isTextSelecting = false;
String _selectedText = '';
List<Map<String, dynamic>> _selectedRanges = [];
GlobalKey _listViewKey = GlobalKey();
int? _selectionStartVerse;
int? _selectionEndVerse;
int? _selectionStartChar;
int? _selectionEndChar;



// Modified _buildVerseItem method
Widget _buildVerseItem(int index) {
  final verse = _verses[index];
  final verseNum = verse['verse'].toString();
  final verseNumber = verse['verse'] as int;
  final isBookmarked = _bookmarked.contains(verseNum);
  final highlightColor = _getHighlightColor(verseNum);
  final verseText = verse['text'] as String;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final textColor = isDark ? Colors.white : Colors.black;

  return GestureDetector(
    key: _verseKeys[verseNumber],
    // onTapDown: (details) {
    //   if (!_isTextSelecting) {
    //     // Show verse menu on tap
    //     final position = details.globalPosition;
    //     _showVerseMenu(context, position, verseNumber);
    //   }
    // },
    onLongPressStart: (details) {
      // _startTextSelection(verseNumber, 0);
       // Show verse menu on tap
        final position = details.globalPosition;
        _showVerseMenu(context, position, verseNumber);
    },
    // onPanStart: (details) {
    //   if (!_isTextSelecting) {
    //     _startTextSelection(verseNumber, 0);
    //   }
    // },
    // onPanUpdate: (details) {
    //   if (_isTextSelecting) {
    //     _updateTextSelection(details.globalPosition);
    //   }
    // },
    onPanEnd: (details) {
      if (_isTextSelecting) { 
        _endTextSelection();
      }
    },
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: highlightColor ??
            (_highlightedVerse == verseNum
                ? Colors.blue.withOpacity(0.3)
                : _isVerseSelected(verseNumber)
                    ? Colors.blue.withOpacity(0.2)
                    : Colors.transparent),
        borderRadius: BorderRadius.circular(8),
        border: isBookmarked
            ? Border(left: BorderSide(color: primaryColor, width: 4))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$verseNumber. ",
            style: TextStyle(
              fontFamily: 'Merriweather',
              fontSize: _fontSize,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          Expanded(
            child: _buildVerseText(verseText, textColor, verseNumber, _verseKeys),
          ),
        ],
      ),
    ),
  );
}


Widget _buildVerseText(String text, Color textColor, int verseNumber, Map<int, GlobalKey> verseKeys) {
  final cleanText = text.replaceAll(RegExp(r'[‹›]'), '');
  final isSelected = _isVerseSelected(verseNumber);
  final selectionData = _getVerseSelectionData(verseNumber);

  final verseKey = verseKeys[verseNumber]; // e.g., "John 3:16"


final noteKey = '$myPopUpBook $myPopUpChapter:$verseNumber';

  final hasNote = _verseNotes.containsKey(noteKey);

  Widget verseWidget;

  if (!isSelected || selectionData == null) {
    verseWidget = _containsTags(text)
        ? bibleVerseHelpers.buildRichText(text, textColor, _fontSize)
        : Text(
            text,
            style: TextStyle(
              fontFamily: 'Merriweather',
              fontSize: _fontSize,
              color: textColor,
            ),
          );
  } else {
    verseWidget = _buildTextWithSelection(text, textColor, selectionData);
  }

  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: verseWidget),
      if (hasNote)
        Padding(
          padding: const EdgeInsets.only(left: 6.0, top: 2.0),
          child: InkWell(
            onTap: (){
              Future.delayed(Duration.zero, ()=> _openNoteDialog(noteKey, text, verseNumber.toString()));
            },
            child: Icon(Icons.sticky_note_2, size: 18, color: Colors.orange)),
        ),
    ],
  );
}



// Build text with selection highlighting
Widget _buildTextWithSelection(String text, Color textColor, Map<String, dynamic> selectionData) {
  final startIndex = selectionData['startIndex'] as int;
  final endIndex = selectionData['endIndex'] as int;
  final cleanText = text.replaceAll(RegExp(r'[‹›]'), '');
  
  List<TextSpan> spans = [];
  
  // Text before selection
  if (startIndex > 0) {
    final beforeText = cleanText.substring(0, startIndex);
    if (_containsTags(text)) {
      spans.addAll(bibleVerseHelpers.parseVerseWithRedWords(beforeText, textColor, _fontSize));
    } else {
      spans.add(TextSpan(
        text: beforeText,
        style: TextStyle(
          fontFamily: 'Merriweather',
          fontSize: _fontSize,
          color: textColor,
        ),
      ));
    }
  }
  
  // Selected text
  final selectedText = cleanText.substring(startIndex, endIndex);
  spans.add(TextSpan(
    text: selectedText,
    style: TextStyle(
      fontFamily: 'Merriweather',
      fontSize: _fontSize,
      color: Colors.white,
      backgroundColor: Colors.blue.withOpacity(0.7),
    ),
  ));
  
  // Text after selection
  if (endIndex < cleanText.length) {
    final afterText = cleanText.substring(endIndex);
    if (_containsTags(text)) {
      spans.addAll(bibleVerseHelpers.parseVerseWithRedWords(afterText, textColor, _fontSize));
    } else {
      spans.add(TextSpan(
        text: afterText,
        style: TextStyle(
          fontFamily: 'Merriweather',
          fontSize: _fontSize,
          color: textColor,
        ),
      ));
    }
  }
  
  return RichText(
    text: TextSpan(children: spans),
  );
}

// Check if verse is selected
bool _isVerseSelected(int verseNumber) {
  if (_selectionStartVerse == null || _selectionEndVerse == null) return false;
  
  final startVerse = math.min(_selectionStartVerse!, _selectionEndVerse!);
  final endVerse = math.max(_selectionStartVerse!, _selectionEndVerse!);
  
  return verseNumber >= startVerse && verseNumber <= endVerse;
}

// Get selection data for a specific verse
Map<String, dynamic>? _getVerseSelectionData(int verseNumber) {
  if (_selectionStartVerse == null || _selectionEndVerse == null) return null;
  
  final startVerse = math.min(_selectionStartVerse!, _selectionEndVerse!);
  final endVerse = math.max(_selectionStartVerse!, _selectionEndVerse!);
  
  if (verseNumber < startVerse || verseNumber > endVerse) return null;
  
  final verse = _verses.firstWhere((v) => v['verse'] == verseNumber);
  final verseText = verse['text'] as String;
  final cleanText = verseText.replaceAll(RegExp(r'[‹›]'), '');
  
  int startIndex = 0;
  int endIndex = cleanText.length;
  
  if (verseNumber == startVerse && _selectionStartChar != null) {
    startIndex = _selectionStartChar!;
  }
  
  if (verseNumber == endVerse && _selectionEndChar != null) {
    endIndex = _selectionEndChar!;
  }
  
  return {
    'verseNum': verseNumber.toString(),
    'startIndex': startIndex,
    'endIndex': endIndex,
    'text': cleanText.substring(startIndex, endIndex),
  };
}

// Start text selection
void _startTextSelection(int verseNumber, int charIndex) {
  setState(() {
    _isTextSelecting = true;
    _selectionStartVerse = verseNumber;
    _selectionEndVerse = verseNumber;
    _selectionStartChar = charIndex;
    _selectionEndChar = charIndex;
    _selectedRanges.clear();
    _selectedText = '';
  });
  
  // Provide haptic feedback
  HapticFeedback.lightImpact();
}

// Update text selection based on touch position
void _updateTextSelection(Offset globalPosition) {
  if (!_isTextSelecting || _selectionStartVerse == null) return;
  
  // Find the verse at the current touch position
  int? targetVerse;
  int? targetChar;
  
  for (int i = 0; i < _verses.length; i++) {
    final verse = _verses[i];
    final verseNumber = verse['verse'] as int;
    final verseKey = _verseKeys[verseNumber];
    
    if (verseKey?.currentContext != null) {
      final renderBox = verseKey!.currentContext!.findRenderObject() as RenderBox;
      final versePosition = renderBox.localToGlobal(Offset.zero);
      final verseSize = renderBox.size;
      
      // Check if touch is within this verse
      if (globalPosition.dy >= versePosition.dy && 
          globalPosition.dy <= versePosition.dy + verseSize.height) {
        targetVerse = verseNumber;
        
        // Calculate approximate character position
        final localPosition = renderBox.globalToLocal(globalPosition);
        final verseText = verse['text'] as String;
        final cleanText = verseText.replaceAll(RegExp(r'[‹›]'), '');
        
        // Approximate character index based on position
        final charWidth = _fontSize * 0.5; // Rough approximation
        final verseNumWidth = _fontSize * 2; // Account for verse number
        final adjustedX = math.max(0, localPosition.dx - verseNumWidth);
        targetChar = math.min(
          (adjustedX / charWidth).round(),
          cleanText.length
        );
        
        break;
      }
    }
  }
  
  if (targetVerse != null) {
    setState(() {
      _selectionEndVerse = targetVerse;
      _selectionEndChar = targetChar ?? 0;
    });
  }
}

// End text selection and build selected text
void _endTextSelection() {
  if (!_isTextSelecting || _selectionStartVerse == null || _selectionEndVerse == null) {
    setState(() {
      _isTextSelecting = false;
      _selectionStartVerse = null;
      _selectionEndVerse = null;
      _selectionStartChar = null;
      _selectionEndChar = null;
    });
    return;
  }
  
  // Build selected text
  _buildSelectedText();
  
  setState(() {
    _isTextSelecting = false;
  });
  
  // Show selection popup if text is selected
  if (_selectedText.isNotEmpty) {
    Future.delayed(const Duration(milliseconds: 100), () {
      _showSelectionPopup();
    });
  }
}

// Build the complete selected text
void _buildSelectedText() {
  if (_selectionStartVerse == null || _selectionEndVerse == null) return;
  
  final startVerse = math.min(_selectionStartVerse!, _selectionEndVerse!);
  final endVerse = math.max(_selectionStartVerse!, _selectionEndVerse!);
  
  List<String> textParts = [];
  _selectedRanges.clear();
  
  for (int verseNum = startVerse; verseNum <= endVerse; verseNum++) {
    final verse = _verses.firstWhere((v) => v['verse'] == verseNum, orElse: () => {});
    if (verse.isEmpty) continue;
    
    final verseText = verse['text'] as String;
    final cleanText = verseText.replaceAll(RegExp(r'[‹›]'), '');
    
    int startIndex = 0;
    int endIndex = cleanText.length;
    
    if (verseNum == startVerse && _selectionStartChar != null) {
      startIndex = _selectionStartChar!;
    }
    
    if (verseNum == endVerse && _selectionEndChar != null) {
      endIndex = _selectionEndChar!;
    }
    
    if (startIndex < endIndex) {
      final selectedPart = cleanText.substring(startIndex, endIndex);
      textParts.add(selectedPart);
      
      _selectedRanges.add({
        'verseNum': verseNum.toString(),
        'startIndex': startIndex,
        'endIndex': endIndex,
        'text': selectedPart,
      });
    }
  }
  
  _selectedText = textParts.join(' ');
}

// Clear selection
void _clearSelection() {
  setState(() {
    _isTextSelecting = false;
    _selectionStartVerse = null;
    _selectionEndVerse = null;
    _selectionStartChar = null;
    _selectionEndChar = null;
    _selectedRanges.clear();
    _selectedText = '';
  });
}

// Show selection popup
void _showSelectionPopup() {
  if (_selectedText.isEmpty) return;
  
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Selected Text'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Selected text:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Container(
              constraints: BoxConstraints(maxHeight: 200),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.withOpacity(0.3)),
              ),
              child: SingleChildScrollView(
                child: Text(
                  _selectedText,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
          ],
        ),
        actions: [
          Wrap(
            spacing: 8,
            children: [
              _buildActionButton(
                icon: Icons.copy,
                label: 'Copy',
                onPressed: () {
                  _copySelectedText();
                  Navigator.of(context).pop();
                },
              ),
              _buildActionButton(
                icon: Icons.highlight,
                label: 'Highlight',
                onPressed: () {
                  _highlightSelectedText();
                  Navigator.of(context).pop();
                },
              ),
              _buildActionButton(
                icon: Icons.bookmark,
                label: 'Bookmark',
                onPressed: () {
                  _bookmarkSelectedText();
                  Navigator.of(context).pop();
                },
              ),
              _buildActionButton(
                icon: Icons.share,
                label: 'Share',
                onPressed: () {
                  _shareSelectedText();
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ],
      );
    },
  ).then((_) {
    // Clear selection after popup closes
    _clearSelection();
  });
}

// Build action button
Widget _buildActionButton({
  required IconData icon,
  required String label,
  required VoidCallback onPressed,
}) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 24),
        style: IconButton.styleFrom(
          backgroundColor: Colors.blue.withOpacity(0.1),
          foregroundColor: Colors.blue,
        ),
      ),
      Text(
        label,
        style: TextStyle(fontSize: 12, color: Colors.blue),
      ),
    ],
  );
}

// Copy selected text
void _copySelectedText() {
  if (_selectedText.isNotEmpty) {
    // Build reference
    String reference = '';
    if (_selectionStartVerse != null && _selectionEndVerse != null) {
      if (_selectionStartVerse == _selectionEndVerse) {
        reference = "$currentBook $currentChapter:$_selectionStartVerse";
      } else {
        reference = "$currentBook $currentChapter:$_selectionStartVerse-$_selectionEndVerse";
      }
    }
    
    final fullText = "$reference\n$_selectedText";
    Clipboard.setData(ClipboardData(text: fullText));
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $reference'),
        backgroundColor: lightPrimaryColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// Highlight selected text
void _highlightSelectedText() {
  if (_selectedText.isNotEmpty && _selectedRanges.isNotEmpty) {
    // Show color picker for the selected text
    Color selectedColor = Colors.yellow;
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Choose Highlight Color'),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: selectedColor,
              onColorChanged: (color) {
                selectedColor = color;
              },
              showLabel: false,
              pickerAreaHeightPercent: 0.8,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                
                // Apply highlight to all selected verses
                for (var range in _selectedRanges) {
                  final verseNum = int.parse(range['verseNum'] as String);
                  await _setHighlight(verseNum, selectedColor);
                }
                
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Text highlighted')),
                );
              },
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );
  }
}

// Bookmark selected text
void _bookmarkSelectedText() {
  if (_selectedText.isNotEmpty && _selectedRanges.isNotEmpty) {
    // Bookmark all selected verses
    for (var range in _selectedRanges) {
      final verseNum = int.parse(range['verseNum'] as String);
      _toggleBookmark(verseNum);
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Verses bookmarked')),
    );
  }
}

// Share selected text
void _shareSelectedText() {
  if (_selectedText.isNotEmpty) {
    // Build reference
    String reference = '';
    if (_selectionStartVerse != null && _selectionEndVerse != null) {
      if (_selectionStartVerse == _selectionEndVerse) {
        reference = "$currentBook $currentChapter:$_selectionStartVerse";
      } else {
        reference = "$currentBook $currentChapter:$_selectionStartVerse-$_selectionEndVerse";
      }
    }
    
    final fullText = "$reference\n\n$_selectedText";
    
    // You can implement actual sharing here using share_plus package
    // For now, we'll just copy to clipboard
    Clipboard.setData(ClipboardData(text: fullText));
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Text copied for sharing')),
    );
  }
}

  // Build floating navigation tab
  Widget _buildFloatingNavigationTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300), // animation duration
  curve: Curves.easeInOut,                     // smooth curve
  top: _isVisible ? 120 : 33,                  // animate between these values
  left: 0,
  right: 0,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width * 0.30),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isDark? darkScaffold : primaryColor,
            borderRadius: BorderRadius.circular(25),
          ),
          child: InkWell(
            onTap: _showBibleNavigationPopup,
            borderRadius: BorderRadius.circular(25),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.menu_book,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "${currentBook.replaceAll(' ', '').substring(0, 3)} $currentChapter",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_drop_down,
                  color: Colors.white,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;

return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      // Use the scaffold's floatingActionButton property for the main play/pause button
      floatingActionButton: Padding(
  padding: const EdgeInsets.only(bottom: 70), // Adjust this value to push it up
  child: FloatingActionButton(
    onPressed: () {
      if (_isAutoScrolling) {
        _stopAutoScroll();
      } else {
        _startAutoScroll();
      }
    },
    backgroundColor: Colors.transparent,
    elevation: 0,
    child: AnimatedOpacity(
      opacity: _isAutoScrolling ? 0.6 : 1.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        padding: const EdgeInsets.all(8.0),
        decoration: BoxDecoration(
          color: _isAutoScrolling
              ? Colors.grey.withOpacity(0.8)
              : lightPrimaryColor.withOpacity(0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(
          _isAutoScrolling ? Icons.pause : Icons.play_arrow,
          color: Colors.white,
        ),
      ),
    ),
  ),
),
floatingActionButtonLocation: FloatingActionButtonLocation.endDocked,

      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              // Scroll START
              if (notification is ScrollStartNotification) {
  logger.d('Started scrolling');
  _lastScrollPosition = _scrollController.offset;
  _scrollEndTimer?.cancel();

  if (!_isAutoScrolling) {
    setState(() {
      _isUserScrolling = true;
    });
  }
  return false;
}


              // Scroll END
              if (notification is ScrollEndNotification && !_isAutoScrolling) {
                double currentPosition = _scrollController.offset;
                double scrollDifference = (currentPosition - _lastScrollPosition).abs();

                logger.d('Scroll ended. Difference: $scrollDifference');

                if (scrollDifference > 50 && scrollDifference <= 100.0) {
  logger.d('Small scroll at end');

  if (!_showAutoScrollControls) {
    setState(() {
      _showAutoScrollControls = true;
    _isAutoScrolling  = true;
    });
  }

  _scrollEndTimer?.cancel(); // Always cancel any previous timers
  _startAutoScroll();
}
                return true;
              }

              // USER SCROLLING
              if (notification is UserScrollNotification) {
                if (notification.direction == ScrollDirection.reverse && _isVisible) {
                  setState(() => _isVisible = false);
                } else if (notification.direction == ScrollDirection.forward && !_isVisible) {
                  setState(() => _isVisible = true);
                }
              }
              return true;
            },
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : GestureDetector(
                    // Now, onTap simply toggles the auto-scroll state
                    onTap: () {
  if (_isAutoScrolling) {
    _stopAutoScroll(); // Will stop it
  } 

  if (_isTextSelecting) {
    _clearSelection();
  }
},

                    child: ListView.builder(
                      key: _listViewKey,
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 160),
                      itemCount: _verses.length,
                      cacheExtent: 2000.0,
                      itemBuilder: (context, index) => _buildVerseItem(index),
                    ),
                  ),
          ),

          // Floating AppBar with animation (manually placed)
          AnimatedSlide(
            duration: const Duration(milliseconds: 300),
            offset: _isVisible ? Offset.zero : const Offset(0, -1),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: _isVisible ? 1.0 : 0.0,
              child: Container(
                height: 100,
                color: isDark ? darkScaffold : primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: SafeArea(
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: widget.onBack,
                        color: Theme.of(context).appBarTheme.iconTheme?.color ?? Colors.white,
                      ),
                      Expanded(
                        child: Center(
                          child: InkWell(
                            onTap: _isTablet(context) ? _showBibleNavigationPopup : null,
                            child: Text(
                              "$currentBook $currentChapter",
                              style: Theme.of(context).appBarTheme.titleTextStyle ??
                                  const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.zoom_out),
                        onPressed: _fontSize > _minFontSize ? _zoomOut : null,
                        tooltip: 'Zoom Out',
                        color: Colors.white,
                      ),
                      IconButton(
                        icon: const Icon(Icons.zoom_in),
                        onPressed: _fontSize < _maxFontSize ? _zoomIn : null,
                        tooltip: 'Zoom In',
                        color: Colors.white,
                      ),
                      PopupMenuButton(
                        icon: const Icon(Icons.more_vert, color: Colors.white),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            child: Row(
                              children: [
                                const Icon(Icons.text_fields),
                                const SizedBox(width: 8),
                                Text('Font Size: ${_fontSize.toInt()}pt'),
                              ],
                            ),
                            onTap: () {},
                          ),
                          PopupMenuItem(
                            child: const Row(
                              children: [
                                Icon(Icons.refresh),
                                SizedBox(width: 8),
                                Text('Reset Zoom'),
                              ],
                            ),
                            onTap: () => Future.delayed(Duration.zero, _resetZoom),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Floating navigation tab
          if (!_isTablet(context)) _buildFloatingNavigationTab(),

          // Pop-up for requested verse
          if (_showRequestedVerse && _isTablet(context))
            Positioned(
              bottom: 80, // Moved up to avoid overlap
              left: 0,
              right: 0,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width * 0.3),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white : primaryColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        "$myPopUpBook ${myPopUpChapter}: $myPopUpVerse",
                        style: TextStyle(
                          fontFamily: 'Merriweather',
                          fontSize: _fontSize,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Auto-scroll controls
          if (_showAutoScrollControls)
             _buildAutoScrollControls(),

          // Chapter navigation buttons
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (currentChapter > 1)
                  Padding(
                    padding: const EdgeInsets.only(left: 20),
                    child: FloatingActionButton(
                      heroTag: 'prev_chapter',
                      mini: true,
                      backgroundColor: isDark ? const Color(0xFF252525) : primaryColor,
                      foregroundColor: Colors.white,
                      child: const Icon(Icons.arrow_back),
                      onPressed: () => _goToChapter(currentChapter - 1),
                    ),
                  ),
                const Spacer(), // Pushes buttons to the edges
                if (_allChapters.isNotEmpty && currentChapter < _allChapters.length)
                  Padding(
                    padding: const EdgeInsets.only(right: 20),
                    child: FloatingActionButton(
                      heroTag: 'next_chapter',
                      mini: true,
                      backgroundColor: isDark ? const Color(0xFF252525) : primaryColor,
                      foregroundColor: Colors.white,
                      child: const Icon(Icons.arrow_forward),
                      onPressed: () => _goToChapter(currentChapter + 1),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

  }
}

// Text selection data structure
class TextSelectionData {
  final String verseNum;
  final int startIndex;
  final int endIndex;
  final String text;
  
  TextSelectionData({
    required this.verseNum,
    required this.startIndex,
    required this.endIndex,
    required this.text,
  });
}