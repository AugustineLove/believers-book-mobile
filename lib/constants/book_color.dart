
import 'package:flutter/material.dart';

Color getBookColor(int bookIndex) {
  // Ordered list of all 66 books
  List<String> books = [
    'Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy',       // 0–4
    'Joshua', 'Judges', 'Ruth',                                        // 5–7
    '1 Samuel', '2 Samuel', '1 Kings', '2 Kings',                      // 8–11
    '1 Chronicles', '2 Chronicles', 'Ezra', 'Nehemiah', 'Esther',     // 12–17
    'Job', 'Psalms', 'Proverbs', 'Ecclesiastes', 'Song of Solomon',   // 18–22
    'Isaiah', 'Jeremiah', 'Lamentations', 'Ezekiel', 'Daniel',        // 23–27
    'Hosea', 'Joel', 'Amos', 'Obadiah', 'Jonah', 'Micah',              // 28–33
    'Nahum', 'Habakkuk', 'Zephaniah', 'Haggai', 'Zechariah', 'Malachi', // 34–39

    // New Testament
    'Matthew', 'Mark', 'Luke', 'John', 'Acts',                         // 40–44
    'Romans', '1 Corinthians', '2 Corinthians', 'Galatians',          // 45–48
    'Ephesians', 'Philippians', 'Colossians', '1 Thessalonians',      // 49–52
    '2 Thessalonians', '1 Timothy', '2 Timothy', 'Titus', 'Philemon', // 53–57
    'Hebrews', 'James', '1 Peter', '2 Peter',                          // 58–61
    '1 John', '2 John', '3 John', 'Jude', 'Revelation'                 // 62–66
  ];

  // Map each book to an author index (0 = Moses, 1 = Paul, etc.)
  Map<String, int> authorIndexMap = {
    // Moses
    'Genesis': 0, 'Exodus': 0, 'Leviticus': 0, 'Numbers': 0, 'Deuteronomy': 0,

    // Joshua
    'Joshua': 1,

    // Judges, Ruth, 1-2 Samuel: traditionally attributed to Samuel
    'Judges': 2, 'Ruth': 2, '1 Samuel': 2, '2 Samuel': 2,

    // 1–2 Kings: possibly Jeremiah or scribes
    '1 Kings': 3, '2 Kings': 3,

    // 1–2 Chronicles, Ezra, Nehemiah: Ezra
    '1 Chronicles': 4, '2 Chronicles': 4, 'Ezra': 4, 'Nehemiah': 4,

    // Esther: unknown
    'Esther': 5,

    // Job: possibly Job, Moses or unknown
    'Job': 6,

    // David
    'Psalms': 7,

    // Solomon
    'Proverbs': 8, 'Ecclesiastes': 8, 'Song of Solomon': 8,

    // Major Prophets
    'Isaiah': 9, 'Jeremiah': 10, 'Lamentations': 10, 'Ezekiel': 11, 'Daniel': 12,

    // Minor Prophets
    'Hosea': 13, 'Joel': 14, 'Amos': 15, 'Obadiah': 16,
    'Jonah': 17, 'Micah': 18, 'Nahum': 19, 'Habakkuk': 20,
    'Zephaniah': 21, 'Haggai': 22, 'Zechariah': 23, 'Malachi': 24,

    // Gospel authors
    'Matthew': 25, 'Mark': 26, 'Luke': 27, 'John': 28,

    // Acts (Luke)
    'Acts': 27,

    // Paul
    'Romans': 29, '1 Corinthians': 29, '2 Corinthians': 29, 'Galatians': 29,
    'Ephesians': 29, 'Philippians': 29, 'Colossians': 29,
    '1 Thessalonians': 29, '2 Thessalonians': 29,
    '1 Timothy': 29, '2 Timothy': 29, 'Titus': 29, 'Philemon': 29,

    // Hebrews: unknown
    'Hebrews': 30,

    // James
    'James': 31,

    // Peter
    '1 Peter': 32, '2 Peter': 32,

    // John
    '1 John': 28, '2 John': 28, '3 John': 28,

    // Jude
    'Jude': 33,

    // John (Revelation)
    'Revelation': 28,
  };

  // Define distinct colors for each author index (adjust/add more as needed)
  List<Color> authorColors = [
    Colors.blue, Colors.green, Colors.brown, Colors.deepOrange, Colors.purple,
    Colors.teal, Colors.indigo, Colors.red, Colors.cyan, Colors.amber,
    Colors.pink, Colors.lightGreen, Colors.deepPurple, Colors.lime, Colors.orange,
    Colors.grey, Colors.lightBlue, Colors.yellow, Colors.blueGrey, Colors.greenAccent,
    Colors.brown.shade300, Colors.teal.shade700, Colors.pinkAccent, Colors.indigo.shade400,
    Colors.deepOrangeAccent, Colors.cyanAccent, Colors.limeAccent, Colors.amberAccent,
    Colors.redAccent, Colors.black, Colors.grey.shade800, Colors.purpleAccent,
    Colors.orangeAccent, Colors.lightBlueAccent,
  ];

  // Return fallback color for invalid index
  if (bookIndex < 0 || bookIndex >= books.length) return Colors.black;

  String bookName = books[bookIndex];
  int authorIndex = authorIndexMap[bookName] ?? (authorColors.length - 1);

  return authorColors[authorIndex % authorColors.length];
}
