import 'package:flutter/material.dart';
import 'bible_books_screen.dart';
import 'bible_chapters_screen.dart';
import 'bible_verse_selector_screen.dart';
import 'bible_verses_screen.dart';

class BibleScreen extends StatefulWidget {
  const BibleScreen({super.key});

  @override
  State<BibleScreen> createState() => _BibleScreenState();
}

class _BibleScreenState extends State<BibleScreen> {
  String? _selectedBook;
  int? _selectedBookIndex;
  int? _selectedChapter;

  // Step 1: Choose book
  void _onBookSelected(String book, int index) {
    setState(() {
      _selectedBook = book;
      _selectedBookIndex = index;
      _selectedChapter = null;
    });
  }

  // Step 2: Choose chapter
  void _onChapterSelected(int chapter) {
    setState(() {
      _selectedChapter = chapter;
    });

    // Navigate to verse selector screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BibleVerseSelectorScreen(
          book: _selectedBook!,
          bookIndex: _selectedBookIndex!,
          chapter: chapter,
          onVerseSelected: (verse) {
            final book = _selectedBook!;
            final bookIndex = _selectedBookIndex!;
            
            // Navigate to verses screen
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BibleVersesScreen(
                  book: book,
                  bookIndex: bookIndex,
                  chapter: chapter,
                  initialVerse: verse,
                  onBack: () {
                    // Pop back to this BibleScreen
                    Navigator.of(context).pop(); // Pop BibleVersesScreen
                    Navigator.of(context).pop(); // Pop BibleVerseSelectorScreen
                    
                    // Reset state to show books
                    _resetToBooks();
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Reset state to show books screen
  void _resetToBooks() {
    if (mounted) {
      setState(() {
        _selectedBook = null;
        _selectedBookIndex = null;
        _selectedChapter = null;
      });
    }
  }

  // Go back from chapter selection to book selection
  void _goBack() {
    setState(() {
      if (_selectedChapter != null) {
        _selectedChapter = null;
      } else if (_selectedBook != null) {
        _selectedBook = null;
        _selectedBookIndex = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedBook == null) {
      return BibleBooksScreen(onBookSelected: _onBookSelected);
    }

    return BibleChaptersScreen(
      book: _selectedBook!,
      bookIndex: _selectedBookIndex!,
      onChapterSelected: _onChapterSelected,
      onBack: _goBack,
    );
  }
}