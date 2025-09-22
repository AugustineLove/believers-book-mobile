import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/helpers/sermons.dart';
import 'package:believers_book/screens/sermon_home_page.dart';
import 'package:believers_book/services/sermons.dart';
import 'package:believers_book/widgets/sermons.dart';
import 'package:collection/collection.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:believers_book/db/sermons_db.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

import 'package:wakelock_plus/wakelock_plus.dart';

class SermonDetailPage extends StatefulWidget {
  int? sermonId;
  int? initialParagraphIndex;
  String? searchedQuery;
  SermonDetailPage({Key? key, this.sermonId, this.initialParagraphIndex, this.searchedQuery}) : super(key: key);

  @override
  State<SermonDetailPage> createState() => _SermonDetailPageState();
}

class _SermonDetailPageState extends State<SermonDetailPage> 
    with WidgetsBindingObserver, TickerProviderStateMixin {
  Map<String, dynamic>? sermon;
  bool _isVisible = true;
  late ScrollController _scrollController;
  
  // FAB Animation
  late AnimationController _fabAnimationController;
  late Animation<double> _fabAnimation;
  bool _isFabExpanded = false;
  
  // Search functionality
  final TextEditingController _searchController = TextEditingController();
  List<SearchResult> _searchResults = [];
  bool _isSearchVisible = false;
  String _searchMode = 'any'; // 'any' or 'exact'
  
  // Auto-scroll functionality
  Timer? _autoScrollTimer;
  bool _isAutoScrolling = false;
  double _autoScrollSpeed = 10.0; // pixels per second
  List<GlobalKey> _paragraphKeys = [];
  
  // Advanced sentence selection functionality
  bool _isSentenceSelectMode = false;
  List<String> _sentences = [];
  int? _selectionStart;
  int? _selectionEnd;
  bool _showSelectionActions = false;
  List<String> _paragraphs = [];
  bool _showAutoScrollControls = false;

    int? startIndex;
  int? endIndex;
  // Flattened list of all sentences with their paragraph index
  late final List<_SentenceData> allSentences;
  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    WidgetsBinding.instance.addObserver(this);
    _scrollController = ScrollController();
    _loadInitialSermon();
    // Initialize FAB animation
    _fabAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fabAnimationController, curve: Curves.easeInOut),
    );
    
    // Add scroll listener for continuous saving
    _scrollController.addListener(() {
      if (widget.sermonId != null) {
        logger.d('Current scroll offset: ${_scrollController.offset}');
        _saveReadingProgress(widget.sermonId!, _scrollController.offset);
      }
    });

    setState(() {
      _isVisible = false;
    });

  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fabAnimationController.dispose();
    _searchController.dispose();
    _stopAutoScroll();
    
    // Save final position when disposing
    if (widget.sermonId != null) {
      SermonService.saveLastSermonId(widget.sermonId!);
      _saveReadingProgress(widget.sermonId!, _scrollController.offset);
    }
    
    _scrollController.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  List<_SentenceData> _splitIntoSentences(List<String> paragraphs) {
    final List<_SentenceData> sentences = [];
    for (int pIndex = 0; pIndex < paragraphs.length; pIndex++) {
      final parts = paragraphs[pIndex].split(RegExp(r'(?<=[.!?])\s+'));
      for (int sIndex = 0; sIndex < parts.length; sIndex++) {
        sentences.add(_SentenceData(
          paragraphIndex: pIndex,
          globalIndex: sentences.length,
          text: parts[sIndex],
        ));
      }
    }
    return sentences;
  }

  void onSentenceTap(int index) {
    setState(() {
      if (startIndex == null) {
        // First tap → start selection
        startIndex = index;
        endIndex = index;
      } else {
        // Second tap → set end and finish selection
        endIndex = index;
      }
    });
  }

  bool _isSelected(int index) {
    if (startIndex == null || endIndex == null) return false;
    final start = startIndex!;
    final end = endIndex!;
    return index >= start && index <= end || index >= end && index <= start;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      if (widget.sermonId != null) {
        _saveReadingProgress(widget.sermonId!, _scrollController.offset);
      }
    }
  }

  void _saveReadingProgress(int sermonId, double offset) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('lastSermonId', sermonId);
    await prefs.setDouble('sermon_${sermonId}_scroll_offset', offset);
    logger.d('Saved scroll progress for sermon $sermonId: $offset');
    
    // Also save to a fallback key for debugging
    await prefs.setDouble('lastScrollOffset', offset);
  }

  Future<void> _loadSermonById(int id, {bool shouldRestoreScroll = false}) async {
    final db = await DatabaseHelper.database;
    final result = db.select(
      'SELECT rowid, title, year, location, full_text FROM sermons WHERE rowid = ?',
      [id],
    );

    if (result.isNotEmpty) {
      final text = result.first['full_text'] as String;
      // Initialize a new key for each paragraph
      final processedText = text.replaceAllMapped(
      RegExp(r'\s*(\d+)\s+'),
      (m) => '\n\n${m[1]} ',
    );
    final paragraphs = processedText.split(RegExp(r'\r?\n\s*\r?\n'));

    _paragraphs = paragraphs;
    // Now, split on one-or-more blank lines.
    _paragraphKeys = List.generate(paragraphs.length, (_) => GlobalKey());
allSentences = _splitIntoSentences(_paragraphs);
    logger.d('All sentences $allSentences');
    
      
      // Process sentences for selection
      _processSentences(text);
      
      setState(() {
        sermon = result.first;
      });
      
      // Update the current sermonId reference
      widget.sermonId = id;
      SermonService.saveLastSermonId(id);
      logger.d('Loaded sermonId: $id');
      
      // Only restore scroll position if explicitly requested (when loading from lastId)
      if (shouldRestoreScroll) {
        await _restoreScrollOffset(id);
      }
    }
  }

  Future<void> _loadSermon() async {
    final db = await DatabaseHelper.database;
    final result = db.select(
      'SELECT rowid, title, year, location, full_text FROM sermons WHERE rowid = ?',
      [widget.sermonId],
    );

    if (result.isNotEmpty) {
      final text = result.first['full_text'] as String;
      final processedText = text.replaceAllMapped(
      RegExp(r'\s*(\d+)\s+'),
      (m) => '\n\n${m[1]} ',
    );
    final paragraphs = processedText.split(RegExp(r'\r?\n\s*\r?\n'));
    _paragraphs = paragraphs;
    allSentences = _splitIntoSentences(_paragraphs);
    logger.d('All sentences $allSentences');
    
    // Now, split on one-or-more blank lines.
    _paragraphKeys = List.generate(paragraphs.length, (_) => GlobalKey());

    logger.d('Paragraph keys initialized: ${_paragraphKeys.length}');

      
      if(widget.initialParagraphIndex != null) {
      logger.d('Initial paragraph index: ${widget.initialParagraphIndex}');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToParagraph(widget.initialParagraphIndex!);
      });
    }
      // Process sentences for selection
      _processSentences(text);
      
      setState(() {
        sermon = result.first;
      });
    
      logger.d('Loaded sermonId: ${widget.sermonId} (from widget - no scroll restore)');
      
      if (widget.sermonId != null) {
        SermonService.saveLastSermonId(widget.sermonId!);
        // No scroll restoration when loading from widget.sermonId
        // User is navigating to a specific sermon, start from top
      }
    }
  }

  Future<void> _restoreScrollOffset(int sermonId) async {
    final prefs = await SharedPreferences.getInstance();
    double offset = prefs.getDouble('sermon_${sermonId}_scroll_offset') ?? 0.0;
    
    // Fallback to old key if new key doesn't exist
    if (offset == 0.0) {
      offset = prefs.getDouble('lastScrollOffset') ?? 0.0;
    }
    
    logger.d('Restoring scroll offset for sermon $sermonId: $offset');

    if (offset > 0) {
      // Try immediately after the frame is built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _attemptScrollRestore(offset, 0);
      });
    }
  }

  void _attemptScrollRestore(double offset, int attempt) {
    const maxAttempts = 5;
    const delays = [100, 300, 500, 1000, 2000]; // milliseconds
    
    if (attempt >= maxAttempts) {
      logger.w('Failed to restore scroll position after $maxAttempts attempts');
      return;
    }

    Future.delayed(Duration(milliseconds: delays[attempt]), () {
      if (_scrollController.hasClients) {
        final maxScroll = _scrollController.position.maxScrollExtent;
        final targetOffset = offset > maxScroll ? maxScroll : offset;
        
        logger.d('Attempt ${attempt + 1}: Scrolling to $targetOffset (max: $maxScroll)');
        
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
      } else {
        logger.d('Attempt ${attempt + 1}: ScrollController has no clients, retrying...');
        _attemptScrollRestore(offset, attempt + 1);
      }
    });
  }

  Future<void> _loadRandomSermon() async {
    final db = await DatabaseHelper.database;
    final result = db.select(
      'SELECT rowid, title, year, location, full_text FROM sermons ORDER BY RANDOM() LIMIT 1'
    );

    if (result.isNotEmpty) {
      final randomSermon = result.first;
      final text = randomSermon['full_text'] as String;
      _paragraphs = text.split(RegExp(r'\r?\n\s*\r?\n'));
     _paragraphKeys = List.generate(_paragraphs.length, (_) => GlobalKey());

      allSentences = _splitIntoSentences(_paragraphs);
    logger.d('All sentences $allSentences');
    
      // Process sentences for selection
      _processSentences(text);
      
      setState(() {
        sermon = randomSermon;
      });
      
      final sermonId = sermon!['rowid'] as int;
      widget.sermonId = sermonId;
      SermonService.saveLastSermonId(sermonId);
      
      // For random sermons, start from the top
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    }
  }

  void _loadInitialSermon() async {
    final lastId = await SermonService.getLastSermonId();
    
    if (widget.sermonId != null) {
      // User navigated to a specific sermon - start from top, no scroll restoration
      logger.d('Loading specific sermon ${widget.sermonId} - no scroll restore');
      await _loadSermon();
    } else if (lastId != null) {
      // User is returning to app - restore their last position
      logger.d('Loading last sermon $lastId - with scroll restore');
      await _loadSermonById(lastId, shouldRestoreScroll: true);
    } else {
      // New user or no saved sermon - load random and start from top
      logger.d('Loading random sermon - no scroll restore');
      await _loadRandomSermon();
    }
  }

  // Advanced sentence processing for selection feature
  List<int> _paragraphBreaks = []; // Track where paragraphs start
  
  void _processSentences(String text) {
    // Clean and process text, preserving paragraph structure
    final processedText = text.replaceAllMapped(
      RegExp(r'\s*(\d+)\s+'),
      (m) => '\n\n${m[1]} ',
    );
    
    // Split into sentences while maintaining their original position
    final sentences = <String>[];
    final paragraphBreaks = <int>[];
    final paragraphs = processedText.split(RegExp(r'\r?\n\s*\r?\n'));
    
    for (final paragraph in paragraphs) {
      if (paragraph.trim().isEmpty) continue;
      
      // Mark the start of a new paragraph
      paragraphBreaks.add(sentences.length);
      
      // Split paragraph into sentences, preserving punctuation
      final paragraphSentences = paragraph
          .split(RegExp(r'(?<=[.!?])\s+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      
      sentences.addAll(paragraphSentences);
    }
    
    _sentences = sentences;
    _paragraphBreaks = paragraphBreaks;
    _clearSelection();
    
    logger.d('Processed ${_sentences.length} sentences in ${paragraphBreaks.length} paragraphs for advanced selection');
  }

  // Advanced sentence selection methods
  void _toggleSentenceSelectMode() {
    setState(() {
      _showSelectionActions = true;
      _isSentenceSelectMode = !_isSentenceSelectMode;
      if (!_isSentenceSelectMode) {
        _clearSelection();
      }
    });
    _toggleFab();
  }

  void _clearSelection() {
    setState(() {
      startIndex = null;
      endIndex = null;
    });
  }

  void _onSentenceTap(int sentenceIndex) {
    logger.d('Tapped sentence $sentenceIndex in selection mode');
    
    if (!_isSentenceSelectMode) return;
    
    setState(() {
      if (_selectionStart == null) {
        // First selection
        _selectionStart = sentenceIndex;
        _selectionEnd = sentenceIndex;
        _showSelectionActions = true;
      } else {
        // Extend or modify selection
        if (sentenceIndex < _selectionStart!) {
          _selectionStart = sentenceIndex;
        } else if (sentenceIndex > _selectionEnd!) {
          _selectionEnd = sentenceIndex;
        } else {
          // Clicked within current selection - adjust boundaries
          final distanceFromStart = (sentenceIndex - _selectionStart!).abs();
          final distanceFromEnd = (sentenceIndex - _selectionEnd!).abs();
          
          if (distanceFromStart < distanceFromEnd) {
            _selectionStart = sentenceIndex;
          } else {
            _selectionEnd = sentenceIndex;
          }
        }
      }
    });
    
    // Provide haptic feedback
    HapticFeedback.selectionClick();
    
    logger.d('Selection: $_selectionStart to $_selectionEnd');
  }

  bool _isSentenceSelected(int index) {
    if (_selectionStart == null || _selectionEnd == null) return false;
    return index >= _selectionStart! && index <= _selectionEnd!;
  }

  String _getSelectedText() {
    if (_selectionStart == null || _selectionEnd == null) return '';
    
    final selectedSentences = <String>[];
    for (int i = startIndex!; i <= endIndex!; i++) {
      if (i < _sentences.length) {
        selectedSentences.add(_sentences[i]);
      }
    }
    
    return selectedSentences.join(' ');
  }

  int _getSelectedCount() {
    if (_selectionStart == null || _selectionEnd == null) return 0;
    return (_selectionEnd! - _selectionStart! + 1);
  }

  // Selection action methods
void _copySelectedSentences() {
  if (startIndex == null || endIndex == null) return;

  final start = startIndex!;
  final end = endIndex!;
  final lower = start < end ? start : end;
  final upper = start < end ? end : start;

  final selectedText = allSentences
      .where((s) => s.globalIndex >= lower && s.globalIndex <= upper)
      .map((s) => s.text)
      .join(" ");

  Clipboard.setData(ClipboardData(text: "$selectedText\n\n${sermon!['year']} - ${sermon!['title']}\nRev. William Marrion Branham"));
  _clearSelection();
  setState(() {
    _isSentenceSelectMode = false;
  });
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text("Copied to clipboard")),
  );
}


  void _shareSelectedText() {
  String textToShare;

  if (_isSentenceSelectMode) {
    // Share only selected sentences
    if (startIndex == null || endIndex == null) return;

    final start = startIndex!;
    final end = endIndex!;
    final lower = start < end ? start : end;
    final upper = start < end ? end : start;

    textToShare = allSentences
        .where((s) => s.globalIndex >= lower && s.globalIndex <= upper)
        .map((s) => s.text)
        .join(" ");
  } else {
    // Share all paragraphs
    textToShare = _paragraphs.join("\n\n");
  }

  if (textToShare.trim().isNotEmpty) {
    Share.share("$textToShare\n\n${sermon!['year']} - ${sermon!['title']}\nRev. William Marrion Branham");
  }
}
  void _highlightSelectedText() {
    final selectedText = _getSelectedText();
    if (selectedText.isEmpty) return;
    
    // You can implement highlighting feature here
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Highlighted ${_getSelectedCount()} sentence(s)'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.yellow,
      ),
    );
  }

  // FAB Animation Methods
  void _toggleFab() {
    setState(() {
      _isFabExpanded = !_isFabExpanded;
    });
    
    if (_isFabExpanded) {
      _fabAnimationController.forward();
    } else {
      _fabAnimationController.reverse();
    }
  }

 void _performSearch(String query) {
    final q = query.trim();
    logger.d('Search query: "$q", mode: $_searchMode');
    
    if (q.isEmpty || sermon == null) {
      setState(() => _searchResults.clear());
      return;
    }

    final fullText = sermon!['full_text'] as String;

    final processedText = fullText.replaceAllMapped(
      RegExp(r'\s*(\d+)\s+'),
      (m) => '\n\n${m[1]} ',
    );

    final paragraphs = processedText.split(RegExp(r'\r?\n\s*\r?\n'));

    List<SearchResult> results = [];
    final words = q.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

    for (int i = 0; i < paragraphs.length; i++) {
      final paragraph = paragraphs[i].trim();
      if (paragraph.isEmpty) continue;

      int matchCount = 0;
      bool hasMatch = false;

      if (_searchMode == 'exact') {
        // Exact phrase mode: search for the complete query as a phrase
        final exactReg = RegExp(RegExp.escape(q), caseSensitive: false);
        if (exactReg.hasMatch(paragraph)) {
          matchCount = exactReg.allMatches(paragraph).length;
          hasMatch = true;
          logger.d('Exact match found in paragraph $i: $matchCount times');
        }
      } else {
        // Any word mode: search for individual words with word boundaries
        // BUT require at least one word to match for the paragraph to be included
        for (final word in words) {
          if (word.isEmpty) continue;
          
          // Use word boundaries to match complete words only
          final wordReg = RegExp(r'\b' + RegExp.escape(word) + r'\b', caseSensitive: false);
          final currentMatches = wordReg.allMatches(paragraph).length;
          
          if (currentMatches > 0) {
            matchCount += currentMatches;
            hasMatch = true;
            logger.d('Word "$word" found $currentMatches times in paragraph $i');
          }
        }
      }

      if (hasMatch) {
        results.add(SearchResult(
          paragraphIndex: i,
          paragraph: paragraph,
          matchCount: matchCount,
        ));
      }
    }

    // Sort results by relevance: higher match count first, then by paragraph order
    results.sort((a, b) {
      if (b.matchCount != a.matchCount) {
        return b.matchCount.compareTo(a.matchCount);
      }
      return a.paragraphIndex.compareTo(b.paragraphIndex);
    });

    setState(() => _searchResults = results);

    // Enhanced debug logging
    logger.d('Search for "$q" ($_searchMode mode) returned ${results.length} paragraph(s).');
    if (results.isNotEmpty) {
      for (final r in results.take(3)) { // Show first 3 results
        final preview = r.paragraph.length > 100 ? '${r.paragraph.substring(0, 100)}...' : r.paragraph;
        logger.d('Result ${r.paragraphIndex}: $preview (${r.matchCount} matches)');
      }
    }
  }



  void _scrollToParagraph(int index) {
    logger.d(_paragraphKeys.length);
    if (index < 0 || index >= _paragraphKeys.length) return;
    final keyContext = _paragraphKeys[index].currentContext;
    logger.d( 'Scrolling to paragraph $index with key: ${_paragraphKeys[index]}');
    if (keyContext != null) {
      // Get the position of the paragraph widget
      final box = keyContext.findRenderObject() as RenderBox;
      final position = box.localToGlobal(Offset.zero, ancestor: context.findRenderObject());
      final offset = _scrollController.offset + position.dy;
      logger.d('Scrolling to paragraph $index at offset $offset');
      _scrollController.animateTo(
        offset - 120, // adjust for padding or app bar height
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );

      setState(() {
        _isSearchVisible = false;
      });
      _toggleFab();
    }
  }

  // Auto-scroll Methods
  void _toggleAutoScroll() {
    logger.d(_isSearchVisible);
    if (_isAutoScrolling) {
      _stopAutoScroll();
    } else {
      _startAutoScroll();
    }
  }

  void _startAutoScroll() {
    _stopAutoScroll(); // Stop any existing timer
    
    setState(() {
      _isAutoScrolling = true;
      _showAutoScrollControls = true;
    });
    
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (_scrollController.hasClients) {
        final currentOffset = _scrollController.offset;
        final maxOffset = _scrollController.position.maxScrollExtent;
        
        if (currentOffset >= maxOffset) {
          _stopAutoScroll();
          return;
        }
        
        final newOffset = currentOffset + (_autoScrollSpeed * 0.05);
        _scrollController.jumpTo(newOffset);
      }
    });
    
    _toggleFab();
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    
    setState(() {
      _isAutoScrolling = false;
      _showAutoScrollControls = false;
    });
  }

  List<TextSpan> _highlightMatches(String paragraph, String query, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lowerParagraph = paragraph.toLowerCase();
    final words = _searchMode == 'exact'
        ? [query.toLowerCase()]
        : query.toLowerCase().split(' ').where((w) => w.isNotEmpty).toList();

    final spans = <TextSpan>[];
    int start = 0;

    while (start < paragraph.length) {
      int matchIndex = -1;
      String? matchedWord;

      for (final word in words) {
        final index = lowerParagraph.indexOf(word, start);
        if (index != -1 && (matchIndex == -1 || index < matchIndex)) {
          matchIndex = index;
          matchedWord = paragraph.substring(index, index + word.length);
        }
      }

      if (matchIndex == -1) {
        spans.add(TextSpan(text: paragraph.substring(start)));
        break;
      }

      if (matchIndex > start) {
        spans.add(TextSpan(text: paragraph.substring(start, matchIndex)));
      }

      spans.add(TextSpan(
        text: matchedWord,
        style: TextStyle(
          backgroundColor: isDark ? primaryColor : Colors.yellow,
          fontWeight: FontWeight.bold,
        ),
      ));

      start = matchIndex + matchedWord!.length;
    }

    return spans;
  }

  List<InlineSpan> _buildSermonTextSpans(BuildContext context) {
  if (sermon == null) return [];

  final List<InlineSpan> allSpans = [];

  // Re-join sentences into a single string to handle paragraph breaks cleanly
  final fullText = _sentences.asMap().entries.map((entry) {
    final i = entry.key;
    final sentence = entry.value;
    final isNewParagraph = _paragraphBreaks.contains(i);
    
    if (isNewParagraph && i > 0) {
      return '\n\n$sentence';
    }
    return sentence;
  }).join(' ');

  // Now, split the text back into sentences for individual tapping
  final List<String> sentencesForTapping = fullText.split(' ');

  for (int i = 0; i < _sentences.length; i++) {
    final sentence = _sentences[i];
    final isSelected = _isSentenceSelected(i);
    final isNewParagraph = _paragraphBreaks.contains(i);

    // Add paragraph break
    if (isNewParagraph && i > 0) {
      allSpans.add(const TextSpan(text: '\n\n'));
    }

    // Use TextSpan with a TapGestureRecognizer for high performance
    allSpans.add(
      TextSpan(
        text: sentence,
        style: DefaultTextStyle.of(context).style.copyWith(
              fontSize: 20,
              height: 1.5,
              // Apply selection styling directly
              fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
              backgroundColor: isSelected ? Colors.blue.withOpacity(0.2) : Colors.transparent,
              color: isSelected ? Colors.blue.shade800 : null,
            ),
        // This is the key to performance!
        recognizer: TapGestureRecognizer()..onTap = () {
          // You might need to adjust how you find the tapped sentence index
          // if this simple mapping isn't 1-to-1 anymore.
          // For now, assuming the original index `i` is correct.
          _onSentenceTap(i);
        },
      ),
    );

    // Add spacing, but not before a new paragraph
    if (i < _sentences.length - 1 && !_paragraphBreaks.contains(i + 1)) {
      allSpans.add(const TextSpan(text: ' '));
    }
  }

  return allSpans;
}

List<Widget> buildParagraphWidgets() {
  final highlightText = _searchController.text.isNotEmpty
      ? _searchController.text
      : widget.searchedQuery ?? '';

  return List.generate(_paragraphs.length, (i) {
    final paragraphText = _insertRandomLineBreaks(
  _stripLeadingNumber(_paragraphs[i]),
  maxLength: 400,
);
return Container(
      key: _paragraphKeys[i],
      padding: const EdgeInsets.only(bottom: 16),
      child: SelectableText.rich(
        TextSpan(
          style: GoogleFonts.roboto(
            fontSize: 23,
            height: 1.7,
          ),
          children: [
            // Paragraph number as part of same text
            TextSpan(
  text: "${i + 1} ",
  style: const TextStyle(
    fontSize: 33,
    fontWeight: FontWeight.w100, // Ultra-thin
    fontFamily: 'Roboto',        // Clean, thin sans-serif
  ),
)
,
            ..._buildHighlightedTextWithBrackets(
              paragraphText,
              highlightText,
            ),
          ],
        ),
      ),
    );
  });
}

List<TextSpan> _buildHighlightedTextWithBrackets(
    String paragraph, String query) {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  if (query.trim().isEmpty && !paragraph.contains(RegExp(r'\[.*?\]'))) {
    return [TextSpan(text: paragraph)];
  }

  final bracketRegex = RegExp(r'\[.*?\]');
  final bracketMatches = bracketRegex.allMatches(paragraph).toList();

  final spans = <TextSpan>[];
  int lastIndex = 0;

  for (final match in bracketMatches) {
    if (match.start > lastIndex) {
      spans.addAll(_applyKeywordHighlight(
        paragraph.substring(lastIndex, match.start),
        query,
        isDark,
      ));
    }

    spans.add(
      TextSpan(
        text: paragraph.substring(match.start, match.end),
        style: const TextStyle(
          color: Color.fromARGB(255, 141, 141, 141),
          fontStyle: FontStyle.italic,
        ),
      ),
    );

    lastIndex = match.end;
  }

  if (lastIndex < paragraph.length) {
    spans.addAll(_applyKeywordHighlight(
      paragraph.substring(lastIndex),
      query,
      isDark,
    ));
  }

  return spans;
}

List<TextSpan> _applyKeywordHighlight(
    String text, String query, bool isDark) {
  if (query.trim().isEmpty) {
    return [TextSpan(text: text)];
  }

  final keywords = query
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();

  if (keywords.isEmpty) {
    return [TextSpan(text: text)];
  }

  final pattern = '(${keywords.map(RegExp.escape).join('|')})';
  final regExp = RegExp(pattern, caseSensitive: false);

  final spans = <TextSpan>[];
  int lastIndex = 0;

  for (final match in regExp.allMatches(text)) {
    if (match.start > lastIndex) {
      spans.add(TextSpan(text: text.substring(lastIndex, match.start)));
    }

    spans.add(
      TextSpan(
        text: text.substring(match.start, match.end),
        style: TextStyle(
          backgroundColor:
              isDark ? primaryColor : const Color(0xFFFFF176),
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    lastIndex = match.end;
  }

  if (lastIndex < text.length) {
    spans.add(TextSpan(text: text.substring(lastIndex)));
  }

  return spans;
}

List<TextSpan> buildStyledSentence(
  String sentence,
  String query,
  TapGestureRecognizer recognizer,
) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final bracketRegex = RegExp(r'\[.*?\]');
  final matches = bracketRegex.allMatches(sentence).toList();

  final spans = <TextSpan>[];
  int lastIndex = 0;

  for (final match in matches) {
    if (match.start > lastIndex) {
      spans.addAll(
        _applyKeywordStringHighlight(
          sentence.substring(lastIndex, match.start),
          query,
          isDark,
          recognizer,
        ),
      );
    }

    spans.add(
      TextSpan(
        text: sentence.substring(match.start, match.end),
        style: const TextStyle(
          color: Color.fromARGB(255, 141, 141, 141),
          fontStyle: FontStyle.italic,
        ),
        recognizer: recognizer,
      ),
    );

    lastIndex = match.end;
  }

  if (lastIndex < sentence.length) {
    spans.addAll(
      _applyKeywordStringHighlight(
        sentence.substring(lastIndex),
        query,
        isDark,
        recognizer,
      ),
    );
  }

  return spans;
}


List<TextSpan> _applyKeywordStringHighlight(
  String text,
  String query,
  bool isDark,
  TapGestureRecognizer recognizer,
) {
  if (query.trim().isEmpty) {
    return [TextSpan(text: text, recognizer: recognizer)];
  }

  final keywords = query
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();

  final pattern = '(${keywords.map(RegExp.escape).join('|')})';
  final regExp = RegExp(pattern, caseSensitive: false);

  final spans = <TextSpan>[];
  int lastIndex = 0;

  for (final match in regExp.allMatches(text)) {
    if (match.start > lastIndex) {
      spans.add(TextSpan(
        text: text.substring(lastIndex, match.start),
        recognizer: recognizer,
      ));
    }

    spans.add(
      TextSpan(
        text: text.substring(match.start, match.end),
        style: TextStyle(
          backgroundColor: isDark ? primaryColor : const Color(0xFFFFF176),
          fontWeight: FontWeight.bold,
        ),
        recognizer: recognizer,
      ),
    );

    lastIndex = match.end;
  }

  if (lastIndex < text.length) {
    spans.add(TextSpan(
      text: text.substring(lastIndex),
      recognizer: recognizer,
    ));
  }

  return spans;
}


String _insertRandomLineBreaks(String text, {int maxLength = 400}) {
  if (text.length <= maxLength) return text;

  final periods = <int>[];
  for (int i = 0; i < text.length; i++) {
    if (text[i] == '.') periods.add(i);
  }

  if (periods.isEmpty) return text;

  // Shuffle the period positions to get random split points
  periods.sort((a, b) => a.compareTo(b)); // always same order


  StringBuffer result = StringBuffer();
  int lastIndex = 0;
  int insertedBreaks = 0;

  for (final periodIndex in periods) {
    // Break only if we're past the maxLength and haven't already inserted too many breaks
    if (periodIndex - lastIndex >= maxLength / 2 && insertedBreaks < 3) {
      result.write(text.substring(lastIndex, periodIndex + 1));
      result.write("\n"); // Line break
      lastIndex = periodIndex + 1;
      insertedBreaks++;
    }
  }

  // Append the remaining text
  result.write(text.substring(lastIndex));

  return result.toString();
}


String _stripLeadingNumber(String text) {
  // Removes "1 ", "1. ", "2. ", etc. at the start of paragraph
  return text.replaceFirst(RegExp(r'^\d+[\.\)]?\s*'), '');
}



String _getSnippetAroundMatch(String paragraph, List<String> searchWords, {int context = 50}) {
  final pattern = RegExp(
    searchWords.map((w) => RegExp.escape(w)).join('|'),
    caseSensitive: false,
  );

  final match = pattern.firstMatch(paragraph);
  if (match == null) {
    // No match, just return the first part
    return paragraph.length > 200 ? '${paragraph.substring(0, 200)}...' : paragraph;
  }

  final start = (match.start - context).clamp(0, paragraph.length);
  final end = (match.end + context).clamp(0, paragraph.length);

  String snippet = paragraph.substring(start, end).trim();

  if (start > 0) snippet = '...$snippet';
  if (end < paragraph.length) snippet = '$snippet...';

  return snippet;
}


Widget _buildSearchHighlightedText(String text, List<String> searchWords) {
  final spans = <TextSpan>[];
  String remaining = text;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  // Build regex that matches any of the search words (partial match included)
  final pattern = RegExp(
    searchWords.map((w) => RegExp.escape(w)).join('|'),
    caseSensitive: false,
  );

  while (remaining.isNotEmpty) {
    final match = pattern.firstMatch(remaining);
    if (match == null) {
      spans.add(TextSpan(text: remaining)); // no match left
      break;
    }

    if (match.start > 0) {
      spans.add(TextSpan(text: remaining.substring(0, match.start)));
    }

    spans.add(
      TextSpan(
        text: remaining.substring(match.start, match.end),
        style: TextStyle(
          backgroundColor: isDark ? primaryColor : Colors.yellow,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : Colors.black,
        ),
      ),
    );

    remaining = remaining.substring(match.end);
  }

  return RichText(
    text: TextSpan(
      style: TextStyle(color:isDark ? Colors.white : Colors.black),
      children: spans,
    ),
  );
}

// Adjust auto-scroll speed
void _adjustScrollSpeed(double delta) {
  setState(() {
    _autoScrollSpeed = (_autoScrollSpeed + delta).clamp(5, 50.0);
  });
}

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
              onPressed: () => _adjustScrollSpeed(-5),
              icon: const Icon(Icons.remove),
              tooltip: 'Slower',
            ),

            const SizedBox(width: 8),

            // Speed indicator
            Text(
              '${(_autoScrollSpeed * 0.1).toStringAsFixed(1)}x',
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
              onPressed: () => _adjustScrollSpeed(5),
              icon: const Icon(Icons.add),
              tooltip: 'Faster',
            ),
          ],
        ),
      ),
    ),
  );
}



  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      body: sermon == null
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                
                NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is UserScrollNotification) {
                      if (notification.direction == ScrollDirection.reverse && _isVisible) {
                        setState((){
                          _isVisible = false;
                          _isFabExpanded = false;
                        });
                      } else if (notification.direction == ScrollDirection.forward && !_isVisible) {
                        setState((){_isVisible = true;
                        _isFabExpanded = false;
                        });
                      }
                    }
                    return true;
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16),
                    child: SingleChildScrollView(
                        controller: _scrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(height: 120),  
                                Text(
                                  sermon!['title'],
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.sofia(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "${sermon!['year']}",
                                  style: GoogleFonts.roboto(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.grey[700],
                                  ),
                                ),
                                Text(
                                  "${sermon!['location']}",
                                  style: GoogleFonts.roboto(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                          const Divider(height: 24), // title, year, location
     if (_isSentenceSelectMode)
  Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: _paragraphs.asMap().entries.map((entry) {
      final pIndex = entry.key;

      // Get sentences for this paragraph
      final paragraphSentences = allSentences
          .where((s) => s.paragraphIndex == pIndex)
          .toList();

      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 23,
              height: 1.7,
              fontFamily: 'Roboto',
            ),
            children: [
              // Paragraph number as part of same text flow
              TextSpan(
                text: "${pIndex + 1} ",
                style: TextStyle(
                  fontSize: 33,
                  fontWeight: FontWeight.w100,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),

              // Sentences
              ...paragraphSentences.asMap().entries.map((entry) {
                final sIndex = entry.key;
                final sentence = entry.value;
                final selected = _isSelected(sentence.globalIndex);

                // Strip number only for first sentence
                String sentenceText = sentence.text;
                if (sIndex == 0) {
                  sentenceText = _stripLeadingNumber(sentenceText);
                }

               return TextSpan(
  children: buildStyledSentence(
    "$sentenceText ",
    '',
    TapGestureRecognizer()..onTap = () => onSentenceTap(sentence.globalIndex),
  ),
  style: TextStyle(
    fontSize: 21,
    height: 1.6,
    color: selected
        ? primaryColor
        : isDark
            ? Colors.white
            : const Color.fromARGB(255, 58, 58, 58),
  ),
);

              }),
            ],
          ),
        ),
      );
    }).toList(),
  )
else
  ...buildParagraphWidgets(),
     SizedBox(height: 150),
    ],
  ),
),
                  ),
                ),

                   // ⬇ Add this *above* the content but *below* UI panels & FABs
          if (!_isSentenceSelectMode)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
               if(_isAutoScrolling) {
                 _stopAutoScroll();
               }
              },
            ),
          ),

                // Floating AppBar with animation
                AnimatedSlide(
                  duration: const Duration(milliseconds: 300),
                  offset: _isVisible ? Offset.zero : const Offset(0, -1),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: _isVisible ? 1.0 : 0.0,
                    child: Container(
                      height: 110,
                      color: isDark ? darkScaffold : primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: SafeArea(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.menu, color: Colors.white),
                                  onPressed: () async {
                                    // Save current position before navigating
                                    if (widget.sermonId != null) {
                                      _saveReadingProgress(widget.sermonId!, _scrollController.offset);
                                    }
                                    
                                    final selectedSermonId = await Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => SermonHomePage()),
                                    );
                            
                                    if (selectedSermonId != null) {
                                      // User selected a specific sermon from menu - no scroll restoration
                                      await _loadSermonById(selectedSermonId, shouldRestoreScroll: false);
                                    }
                                  },
                                ),
                                if (_isSentenceSelectMode && _selectionStart != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${_getSelectedCount()} sentences selected',
                                      style: const TextStyle(color: Colors.white, fontSize: 12),
                                    ),
                                  ),
                                  
                              ],
                            ),
                            Expanded(
                              child: Center(
                                child: InkWell(
                                  child: Text(
                                    "${sermon!['year']} - ${sermon!['title']}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Slimmer & Cleaner Selection Actions Panel
if (_showSelectionActions && _isSentenceSelectMode)
  Positioned(
    top: 30,
    left: 1,
    right: 1,
    child: Container(
     color: isDark ? darkScaffold : Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildActionButton(
              icon: Icons.copy,
              label: 'Copy',
              color: Colors.green,
              onTap: _copySelectedSentences,
            ),
            _buildActionButton(
              icon: Icons.share,
              label: 'Share',
              color: Colors.blue,
               onTap: _shareSelectedText,
            ),
            _buildActionButton(
              icon: Icons.clear,
              label: 'Clear',
              color: const Color.fromARGB(255, 214, 129, 0),
               onTap: _clearSelection,
            ),
            _buildActionButton(
              icon: Icons.clear,
              label: 'Exit',
              color: Colors.red,
              onTap: (){
                _clearSelection();
                setState(() {
          _showSelectionActions = false;
          _isSentenceSelectMode = false;
        });
              },
            ),                                  
          ],
        ),
      ),
    ),
  ),

                // Search Panel
                if (_isSearchVisible)
                  Positioned(
                    top: 120,
                    left: 16,
                    right: 16,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? const Color.fromARGB(255, 43, 43, 43) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: isDark ? Colors.transparent : const Color.fromARGB(255, 219, 219, 219),
                            blurRadius: 1,
                            spreadRadius: 1,
                          ),
                        ]
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _searchController,
                                        decoration: InputDecoration(
                                          hintText: 'Search in sermon...',
                                          border: OutlineInputBorder(),
                                          isDense: true,
                                          suffixIcon: InkWell(
                                            onTap: () {
                                              _searchController.clear();
                                            },
                                            child: Icon(Icons.clear, color: Colors.grey)),
                                        ),
                                        onChanged: (value){
                                          _performSearch(_searchController.text);
                                        }
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.cancel_outlined),
                                      onPressed: () {
                                        setState(() {
                                          _isSearchVisible = false;
                                          _searchResults.clear();
                                        });
                                        _searchController.clear();
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: RadioListTile<String>(
                                        title: const Text('Any Word'),
                                        value: 'any',
                                        groupValue: _searchMode,
                                        onChanged: (value) {
                                          setState(() {
                                            _searchMode = value!;
                                          });
                                          _performSearch(_searchController.text);
                                        },
                                        dense: true,
                                      ),
                                    ),
                                    Expanded(
                                      child: RadioListTile<String>(
                                        title: const Text('Exact Phrase'),
                                        value: 'exact',
                                        groupValue: _searchMode,
                                        onChanged: (value) {
                                          setState(() {
                                            _searchMode = value!;
                                          });
                                          _performSearch(_searchController.text);
                                        },
                                        dense: true,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (_searchResults.isNotEmpty)
                            SizedBox(
                              height: 300,
                              child: ListView.builder(
                                itemCount: _searchResults.length,
                                itemBuilder: (context, index) {
                                  final result = _searchResults[index];
                                  return Container(
                                    decoration: BoxDecoration(
                                      border: Border(bottom: BorderSide(width: 0.3))
                                    ),
                                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                    child: ListTile(
                                      title: _buildSearchHighlightedText(
                                        _getSnippetAroundMatch(
                                          result.paragraph,
                                          _searchController.text.trim().split(RegExp(r'\s+')),
                                          context: 80, // characters before/after match
                                        ),
                                        _searchController.text.trim().split(RegExp(r'\s+')),
                                      ),

                                      subtitle: Text('${result.matchCount} match(es)'),
                                      onTap: () => _scrollToParagraph(result.paragraphIndex),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                   if (_showAutoScrollControls)
             _buildAutoScrollControls(),
              ],
            ),
      floatingActionButton: Stack(
        clipBehavior: Clip.none,
        children: [
          // Sentence selection FAB
          Positioned(
            bottom: 130,
            right: 5,
            child: AnimatedBuilder(
              animation: _fabAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(_isFabExpanded ? 0 : 160, -60 * _fabAnimation.value),
                  child: Opacity(
                    opacity: _fabAnimation.value,
                    child: FloatingActionButton(
                      heroTag: "sentence_select",
                      mini: true,
                      backgroundColor: _isSentenceSelectMode ? Colors.orange : Colors.purple,
                      onPressed: _toggleSentenceSelectMode,
                      child: Icon(
                        _isSentenceSelectMode ? Icons.check_circle : Icons.format_quote,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Search FAB
          Positioned(
            bottom: 75,
            right: 5,
            child: AnimatedBuilder(
              animation: _fabAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(_isFabExpanded ? 0 : 160, -60 * _fabAnimation.value),
                  child: Opacity(
                    opacity: _fabAnimation.value,
                    child: FloatingActionButton(
                      heroTag: "search",
                      mini: true,
                      backgroundColor: Colors.blue,
                      onPressed: () {
                        setState(() {
                          _isSearchVisible = !_isSearchVisible;
                        });
                        if (!_isSearchVisible) {
                          _searchController.clear();
                          _searchResults.clear();
                        }
                        _toggleFab();
                      },
                      child: const Icon(Icons.search, color: Colors.white),
                    ),
                  ),
                );
              },
            ),
          ),

          // Auto-scroll FAB
          Positioned(
            bottom: 20,
            right: 5,
            child: AnimatedBuilder(
              animation: _fabAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(_isFabExpanded ? 0 : 160, -60 * _fabAnimation.value),
                  child: Opacity(
                    opacity: _fabAnimation.value,
                    child: FloatingActionButton(
                      heroTag: "autoscroll",
                      mini: true,
                      backgroundColor: _isAutoScrolling ? Colors.red : Colors.green,
                      onPressed: _toggleAutoScroll,
                      child: Icon(
                        _isAutoScrolling ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Main FAB
          Positioned(
            bottom: 0,
            right: 0,
            child: FloatingActionButton(
              backgroundColor: isDark ? primaryColor : primaryColor,
              heroTag: "main",
              onPressed: _toggleFab,
              child: AnimatedRotation(
                turns: _isFabExpanded ? 0.125 : 0,
                duration: const Duration(milliseconds: 300),
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SearchResult {
  final int paragraphIndex;
  final String paragraph;
  final int matchCount;

  SearchResult({
    required this.paragraphIndex,
    required this.paragraph,
    required this.matchCount,
  });
}
class _SentenceData {
  final int paragraphIndex;
  final int globalIndex;
  final String text;
  _SentenceData({
    required this.paragraphIndex,
    required this.globalIndex,
    required this.text,
  });
}