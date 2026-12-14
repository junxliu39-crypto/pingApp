import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ping_session.dart';

class HistoryService {
  static const String _keyHistory = 'ping_history_sessions';

  // Load all sessions
  Future<List<PingSession>> loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? jsonList = prefs.getStringList(_keyHistory);
      if (jsonList == null) return [];

      return jsonList
          .map((item) {
            try {
              return PingSession.fromJson(json.decode(item) as Map<String, dynamic>);
            } catch (_) {
              return null;
            }
          })
          .whereType<PingSession>()
          .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp)); // Most recent first
    } catch (_) {
      return [];
    }
  }

  // Save a new session
  Future<void> saveSession(PingSession session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final history = await loadHistory();
      
      // Keep list length under control (e.g., max 50 sessions)
      if (history.length >= 50) {
        history.removeLast();
      }
      history.insert(0, session);

      final List<String> jsonList = history.map((s) => json.encode(s.toJson())).toList();
      await prefs.setStringList(_keyHistory, jsonList);
    } catch (_) {}
  }

  // Delete a specific session
  Future<void> deleteSession(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final history = await loadHistory();
      history.removeWhere((session) => session.id == id);

      final List<String> jsonList = history.map((s) => json.encode(s.toJson())).toList();
      await prefs.setStringList(_keyHistory, jsonList);
    } catch (_) {}
  }

  // Clear all history
  Future<void> clearHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyHistory);
    } catch (_) {}
  }
}
