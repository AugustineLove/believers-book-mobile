import 'dart:async';

import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/helpers/font_helpers.dart';
import 'package:believers_book/models/hymn.dart';
import 'package:believers_book/providers/font_provider.dart';
import 'package:believers_book/providers/hymn_font_provider.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

class HymnDetailScreen extends StatefulWidget {
  final Hymn hymn;
  final List<Hymn> hymns;
  final int index;
  final double fontSize;
  

  const HymnDetailScreen({
    super.key,
    required this.hymn,
    required this.hymns,
    required this.index,
    required this.fontSize,
  });

  @override
  State<HymnDetailScreen> createState() => _HymnDetailScreenState();
}

class _HymnDetailScreenState extends State<HymnDetailScreen> {


  double _hymnFontSize = HymnFontProvider().hymnFontSize;
  static const double _minFontSize = 12.0;
  static const double _maxFontSize = 32.0;
  static const double _hymnFontSizeStep = 2.0;
  FontHelpers fontHelper = FontHelpers();

   //Auto scroll logic
  Timer? _scrollEndTimer;
  bool _isAutoScrolling = false;
  double _scrollSpeed = 20; // Pixels per second
  Timer? _autoScrollTimer;
  bool _showAutoScrollControls = false;
  double _autoScrollSpeed = 1.0;
  double _lastScrollPosition = 0.0;
  bool _isUserScrolling = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    setState(() {
      final hymnFontProvider = Provider.of<HymnFontProvider>(context, listen: false);
      _hymnFontSize = hymnFontProvider.hymnFontSize;
    });
  }

  @override
  void dispose(){
    super.dispose();
    _scrollController.dispose();
  }



  void _showZoomFeedback(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("$message (${_hymnFontSize.toInt()}pt)"),
          duration: const Duration(milliseconds: 1000),
          backgroundColor: lightPrimaryColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _zoomIn() {
    final hymnFontProvider = Provider.of<HymnFontProvider>(context, listen: false);
    hymnFontProvider.increaseFontSize();

    setState(() {
      _hymnFontSize = hymnFontProvider.hymnFontSize;
    });
    fontHelper.saveHymnFontSize(_hymnFontSize);
    _showZoomFeedback("Zoomed In");
  }

  void _resetZoom() {
    final hymnFontProvider = Provider.of<HymnFontProvider>(context, listen: false);
    hymnFontProvider.resetFontSize();
    setState(() {
      _hymnFontSize = hymnFontProvider.hymnFontSize;
    });
    fontHelper.saveHymnFontSize(_hymnFontSize);
    _showZoomFeedback("Reset to Default");
  }

  void _zoomOut() {
    final hymnFontProvider = Provider.of<HymnFontProvider>(context, listen: false);
    hymnFontProvider.decreaseFontSize();
    setState(() {
      _hymnFontSize = hymnFontProvider.hymnFontSize;
    });

    fontHelper.saveHymnFontSize(_hymnFontSize);
    _showZoomFeedback("Zoomed Out");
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


  @override
  Widget build(BuildContext context) {
    final verses = _splitVerses(widget.hymn.content);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      appBar: AppBar(
        
        title: Text(
          "${widget.hymn.number}. ${widget.hymn.title}",
        ),
        centerTitle: true,
       backgroundColor: isDark ? darkScaffold : primaryColor,
        iconTheme: Theme.of(context).appBarTheme.iconTheme ?? const IconThemeData(color: Colors.white),
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle ??
            const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            actions: [
              IconButton(
                  icon: const Icon(Icons.zoom_out),
                  onPressed: _hymnFontSize > _minFontSize ? _zoomOut : null,
                  tooltip: 'Zoom Out',
                  color: Colors.white,
                ),
                IconButton(
                  icon: const Icon(Icons.zoom_in),
                  onPressed: _hymnFontSize < _maxFontSize ? _zoomIn : null,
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
                          Text('Font Size: ${_hymnFontSize.toInt()}pt'),
                        ],
                      ),
                      onTap: () {}, // Keep empty to prevent menu from closing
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
      ),]),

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


      body: GestureDetector(
        // onHorizontalDragEnd: (details) {
        //   if (details.primaryVelocity != null) {
        //     if (details.primaryVelocity! > 0) _goToPrevious(context);
        //     if (details.primaryVelocity! < 0) _goToNext(context);
        //   }
        // },
        child: Stack(
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [darkScaffold, darkScaffold]
                      : [Colors.white, Colors.white],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
                  child: Column(
  crossAxisAlignment: CrossAxisAlignment.center, // center items
  mainAxisSize: MainAxisSize.min,
  children: [
    Center(
      child: Text(
        widget.hymn.title,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Merriweather',
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : primaryColor,
        ),
      ),
    ),
    const SizedBox(height: 24),
    ...verses.map((v) => _buildVerseTile(v, textColor)).toList(),
  ],
),

                ),
              ),
            ),
            // Left Button
if (widget.index > 0)
  Positioned(
    bottom: 20,
    left: 16,
    child: FloatingActionButton(
      heroTag: "prev",
      mini: true,
      backgroundColor: isDark? Color.fromARGB(255, 37, 37, 37) : primaryColor,
      foregroundColor: Colors.white, // Force icon color
      child: const Icon(Icons.arrow_back),
      onPressed: () => _goToPrevious(context),
    ),
  ),

// Right Button
if (widget.index < widget.hymns.length - 1)
  Positioned(
    bottom: 20,
    right: 16,
    child: FloatingActionButton(
      heroTag: "next",
      mini: true,
      backgroundColor: isDark? Color.fromARGB(255, 37, 37, 37) : primaryColor,
      foregroundColor: Colors.white, // Force icon color
      child: const Icon(Icons.arrow_forward),
      onPressed: () => _goToNext(context),
    ),
  ),
   // Auto-scroll controls
          if (_showAutoScrollControls)
             _buildAutoScrollControls(),


          ],
        ),
      ),
    );
  }

  List<String> _splitVerses(String content) {
    final lines = content.split('\n');
    List<String> verses = [];
    String current = "";

    for (var line in lines) {
      if (line.trim().toLowerCase().startsWith("verse ")) {
        if (current.isNotEmpty) {
          verses.add(current.trim());
          current = "";
        }
        current += "$line\n";
      } else {
        current += "$line\n";
      }
    }

    if (current.isNotEmpty) {
      verses.add(current.trim());
    }

    return verses;
  }

  Widget _buildVerseTile(String verse, Color textColor) {
    final lines = verse.trim().split('\n');
    final title = lines.first;
    final bodyLines = lines.sublist(1);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 32.0),
      child: Column(
        children: [
          SelectableText(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w600,
              color: textColor,
              fontFamily: 'Merriweather',
            ),
          ),
          const SizedBox(height: 10),
          Padding(
  padding: const EdgeInsets.symmetric(vertical: 20.0),
  child: SelectableText.rich(
    TextSpan(
      children: bodyLines.expand((line) {
        // When there's an empty line, treat it as the end of a verse
        if (line.trim().isEmpty) {
          return [
            const TextSpan(text: '\n\n\n'), // Extra spacing between verses
          ];
        }

        // Style "CHORUS" differently
        if (line.trim().toUpperCase() == "CHORUS") {
          return [
            TextSpan(
              text: "$line\n",
              style: TextStyle(
                fontSize: _hymnFontSize + 2,
                height: 1.8,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: isDark ? Colors.amber : primaryColor,
                fontFamily: 'DancingScript',
                decoration: TextDecoration.underline,
                decorationColor: isDark ? Colors.amber : primaryColor,
                decorationThickness: 0.5,
              ),
            ),
          ];
        }

        // Regular lines
        return [
          TextSpan(
            text: "$line\n",
            style: TextStyle(
              fontSize: _hymnFontSize,
              height: 1.8,
              fontWeight: FontWeight.w400,
              color: textColor,
              fontFamily: 'Merriweather',
            ),
          ),
        ];
      }).toList(),
    ),
    textAlign: TextAlign.center,
  ),
),


        ],
      ),
    );
  }

  void _goToPrevious(BuildContext context) {
    if (widget.index > 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HymnDetailScreen(
            hymn: widget.hymns[widget.index - 1],
            hymns: widget.hymns,
            index: widget.index - 1,
            fontSize: _hymnFontSize, // Pass the font size to the next screen
          ),
        ),
      );
    }
  }

  void _goToNext(BuildContext context) {
    if (widget.index < widget.hymns.length - 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HymnDetailScreen(
            hymn: widget.hymns[widget.index + 1],
            hymns: widget.hymns,
            index: widget.index + 1,
            fontSize: _hymnFontSize, // Pass the font size to the next screen
          ),
        ),
      );
    }
  }
}