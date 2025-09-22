import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../constants/bible_books.dart'; // add this at the top

class BibleDB {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await initDB();
    return _db!;
  }

  static Future<Database> initDB() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, "bible.db");

    // Copy from assets only the first time
    if (!File(path).existsSync()) {
      ByteData data = await rootBundle.load("assets/bible/bible.db");
      List<int> bytes =
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await File(path).writeAsBytes(bytes);
    }

    return await openDatabase(path, readOnly: true);
  }

  static Future<List<String>> getBooks() async {
    // Just return the list of names directly
    return bibleBookNames;
  }

  static Future<List<int>> getChaptersByIndex(int bookNumber) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT DISTINCT chapter FROM verses WHERE book = ? ORDER BY chapter",
      [bookNumber],
    );
    return result.map((e) => e['chapter'] as int).toList();
  }

  static Future<List<Map<String, dynamic>>> getVersesByIndex(int bookNumber, int chapter) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT verse, text FROM verses WHERE book = ? AND chapter = ?",
      [bookNumber, chapter],
    );

    return result.map((verse) {
      final cleanedText = _cleanVerse(verse['text'] as String? ?? '');
      return {
        'verse': verse['verse'],
        'text': cleanedText,
      };
    }).toList();
  }

  static String _cleanVerse(String input) {
    final tagRegex = RegExp(r'<[^<>]*>', multiLine: true);
    return input.replaceAll(tagRegex, '').trim();
  }

  static Future<List<Map<String, dynamic>>> searchVerses({
    required String keyword,
    required int startBook,
    required int endBook,
    bool exactPhrase = false, // New parameter for exact phrase search
  }) async {
    final db = await database;

    if (exactPhrase) {
      // For exact phrase search, search for the entire phrase as is
      final cleanedKeyword = keyword.replaceAll(RegExp(r'[^\w\s]'), '').toLowerCase();
      
      if (cleanedKeyword.trim().isEmpty) {
        return []; // No keyword to search for
      }

      final result = await db.rawQuery('''
        SELECT book, chapter, verse, text
        FROM verses
        WHERE book BETWEEN ? AND ? 
        AND REPLACE(REPLACE(REPLACE(LOWER(text), ',', ''), '.', ''), ';', '') LIKE ?
        ORDER BY book, chapter, verse
      ''', [startBook, endBook, '%$cleanedKeyword%']);

      return result;
    } else {
      // Original logic for word-by-word search
      // 1. Clean and normalize the keyword: remove punctuation and make lowercase
      final cleanedKeyword = keyword.replaceAll(RegExp(r'[^\w\s]'), '').toLowerCase();

      // 2. Split the keyword into individual words
      final keywords = cleanedKeyword.split(' ').where((s) => s.isNotEmpty).toList();

      if (keywords.isEmpty) {
        return []; // No keywords to search for
      }

      // 3. Build the WHERE clause dynamically for each keyword
      final List<String> conditions = [];
      final List<dynamic> args = [startBook, endBook];

      for (final word in keywords) {
        // Each word must be present in the cleaned text
        conditions.add("REPLACE(REPLACE(REPLACE(LOWER(text), ',', ''), '.', ''), ';', '') LIKE ?");
        args.add('%$word%');
      }

      final whereClause = "book BETWEEN ? AND ? AND " + conditions.join(" AND ");

      final result = await db.rawQuery('''
        SELECT book, chapter, verse, text
        FROM verses
        WHERE $whereClause
        ORDER BY book, chapter, verse
      ''', args);

      return result;
    }
  }

  static Future<List<Map<String, dynamic>>> getAllBooks() async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT DISTINCT book FROM verses ORDER BY book",
    );

    // Convert to a list of maps with book index and name
    return result.map((row) {
      final bookIndex = row['book'] as int;
      return {
        'index': bookIndex,
        'name': bibleBookNames[bookIndex - 1], // Assuming 1-based indexing in DB
      };
    }).toList();
  }
}