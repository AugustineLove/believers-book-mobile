import 'dart:io';
import 'package:believers_book/constants/global_constants.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart'; // new

const int dbVersion = 6;

class DatabaseHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = p.join(documentsDirectory.path, "sermons.db");

    final prefs = await SharedPreferences.getInstance();
    int? storedVersion = prefs.getInt("sermonsDbVersion");

    if (!await File(path).exists() || storedVersion != dbVersion) {
      logger.d("Copying new sermons.db from assets...");
      ByteData data = await rootBundle.load("assets/sermons.db");
      List<int> bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await File(path).writeAsBytes(bytes, flush: true);
      await prefs.setInt("sermonsDbVersion", dbVersion);
    } else {
      logger.d("Using existing sermons.db (version $storedVersion)");
    }

    // sqlite3.open gives you full FTS5 support
    return sqlite3.open(path);
  }
}
