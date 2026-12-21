
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AiInsightHistoryService {
  static const String _historyKey = 'smart_spend_ai_insights_history_v1';

  // Save a successful Gemini result.
  static Future<void> save(String text) async {
    final prefs = await SharedPreferences.getInstance();

    final List<dynamic> history = jsonDecode(
      prefs.getString(_historyKey) ?? '[]',
    ) as List<dynamic>;

    final entry = {
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'text': text,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    };

    history.insert(0, entry);

    await prefs.setString(_historyKey, jsonEncode(history));
  }

  // Get saved results, newest first.
  static Future<List<Map<String, dynamic>>> getAll() async {
    final prefs = await SharedPreferences.getInstance();

    try {
      final List<dynamic> history = jsonDecode(
        prefs.getString(_historyKey) ?? '[]',
      ) as List<dynamic>;

      return history
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList()
        ..sort(
              (a, b) => (b['createdAt'] as int)
              .compareTo(a['createdAt'] as int),
        );
    } catch (_) {
      return [];
    }
  }

  // Delete one history entry.
  static Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();

    final history = await getAll();
    history.removeWhere((item) => item['id'] == id);

    await prefs.setString(_historyKey, jsonEncode(history));
  }
}
