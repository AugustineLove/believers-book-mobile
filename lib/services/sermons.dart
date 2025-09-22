import 'package:shared_preferences/shared_preferences.dart';

class SermonService {
  static const _lastSermonKey = 'last_sermon_id';

  static Future<void> saveLastSermonId(int id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastSermonKey, id);
  }

  static Future<int?> getLastSermonId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_lastSermonKey);
  }
}
