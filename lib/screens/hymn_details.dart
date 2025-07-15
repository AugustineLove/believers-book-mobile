import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/models/hymn.dart';
import 'package:believers_book/providers/font_provider.dart';
import 'package:flutter/material.dart';

class HymnDetailScreen extends StatefulWidget {
  final Hymn hymn;
  final List<Hymn> hymns;
  final int index;

  const HymnDetailScreen({
    super.key,
    required this.hymn,
    required this.hymns,
    required this.index,
  });

  @override
  State<HymnDetailScreen> createState() => _HymnDetailScreenState();
}

class _HymnDetailScreenState extends State<HymnDetailScreen> {
  double hymnFont = FontProvider().currentFontSize;
  @override
  Widget build(BuildContext context) {
    final verses = _splitVerses(widget.hymn.content);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white70 : Colors.black87;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "${widget.hymn.number}. ${widget.hymn.title}",
        ),
        centerTitle: true,
       backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? primaryColor,
        iconTheme: Theme.of(context).appBarTheme.iconTheme ?? const IconThemeData(color: Colors.white),
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle ??
            const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
      ),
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
                      ? [const Color(0xFF1C1C1C), const Color(0xFF121212)]
                      : [Colors.white, Colors.white],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                child: SingleChildScrollView(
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 32.0),
      child: Column(
        children: [
          Text(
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
          Column(
            children: bodyLines.map((line) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  line,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: hymnFont,
                    height: 1.8,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                    fontFamily: 'Merriweather',
                  ),
                ),
              );
            }).toList(),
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
          ),
        ),
      );
    }
  }
}