import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/db/sermons_db.dart';
import 'package:sqlite3/sqlite3.dart';

/// Fetch all sermons with optional sorting.
/// [sortBy] can be "year" or "location".
Future<List<Map<String, dynamic>>> getAllSermons({String sortBy = "year"}) async {
  final db = await DatabaseHelper.database;
  String orderColumn = (sortBy == "location") ? "location" : "year";
  final ResultSet result = db.select(
    'SELECT rowid, title, year, location FROM sermons ORDER BY $orderColumn ASC'
  );

  return result.map((row) => {
    'rowid': row['rowid'],
    'title': row['title'],
    'year': row['year'],
    'location': row['location']
  }).toList();
}

/// Search sermons in database.
/// [query] is the search text.
/// [searchField] can be "title" or "full".
/// [searchType] can be "all" (all words) or "exact" (exact phrase).
/// [sortBy] can be "year" or "location".
Future<List<Map<String, dynamic>>> searchSermons(
  String query, {
  String sortBy = 'year',
  String searchField = 'full',
  String searchType = 'all',
  int? titleYear,
  int? textYear,
}) async {
  final db = await DatabaseHelper.database;
  List<String> conditions = [];
  List<dynamic> args = [];

  if (query.isNotEmpty) {
    if (searchType == 'exact') {
      conditions.add(searchField == 'title' ? 'title LIKE ?' : 'full_text LIKE ?');
      args.add('%$query%');
    } else {
      final tokens = query.split(' ').where((t) => t.isNotEmpty).toList();
      for (var token in tokens) {
        conditions.add(searchField == 'title' ? 'title LIKE ?' : 'full_text LIKE ?');
        args.add('%$token%');
      }
    }
  }

  if (searchField == 'title' && titleYear != null) {
    conditions.add('year = ?');
    args.add(titleYear);
  }

  if (searchField == 'full' && textYear != null) {
    conditions.add('year = ?');
    args.add(textYear);
  }

  final whereClause = conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';

  // Fetch full_text so we can find paragraph and snippet
  final sql = '''
    SELECT rowid, title, year, location, full_text
    FROM sermons
    $whereClause
    ORDER BY ${sortBy == 'location' ? 'location ASC' : 'year DESC'}
  ''';

  final rawResults = await db.select(sql, args);

  List<Map<String, dynamic>> results = [];

  for (var row in rawResults) {
    final fullText = row['full_text'] as String;

    final processedText = fullText.replaceAllMapped(
      RegExp(r'\s*(\d+)\s+'),
      (m) => '\n\n${m[1]} ',
    );

    final paragraphs = processedText.split(RegExp(r'\r?\n\s*\r?\n'));
int matchIndex = 0;
    String snippet = '';

    for (int i = 0; i < paragraphs.length; i++) {
      final paraLower = paragraphs[i].toLowerCase();
      if (paraLower.contains(query.toLowerCase())) {
        matchIndex = i;
        logger.d('Found match in paragraph $i: ${paragraphs[i]}');

        // Trim snippet to ~200 chars around match
        final matchPos = paraLower.indexOf(query.toLowerCase());
        final start = (matchPos - 100).clamp(0, paragraphs[i].length);
        final end = (matchPos + query.length + 100).clamp(0, paragraphs[i].length);
        snippet = paragraphs[i].substring(start, end).trim();
        break;
      }
    }

    results.add({
      'rowid': row['rowid'],
      'title': row['title'],
      'year': row['year'],
      'location': row['location'],
      'snippet': snippet,
      'paragraphIndex': matchIndex,
    });
  }

  return results;
}
