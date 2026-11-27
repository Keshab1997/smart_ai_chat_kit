import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiPromptCache {
  static const String _kCachePrefsKey = 'ai_prompt_cache.entries_v1';

  final SharedPreferences _prefs;
  final int maxEntries;
  final Duration ttl;
  final DateTime Function() _now;

  AiPromptCache({
    required SharedPreferences prefs,
    this.maxEntries = 40,
    this.ttl = const Duration(days: 7),
    DateTime Function()? now,
  })  : _prefs = prefs,
        _now = now ?? DateTime.now;

  static String computeKey({
    required String prompt,
    String systemPrompt = '',
    String modelId = 'default',
  }) {
    final normalizedPrompt =
        prompt.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    final payload = '$modelId|${systemPrompt.trim()}|$normalizedPrompt';
    return sha256.convert(utf8.encode(payload)).toString();
  }

  String? lookup({
    required String prompt,
    String systemPrompt = '',
    String modelId = 'default',
  }) {
    final key = computeKey(
      prompt: prompt,
      systemPrompt: systemPrompt,
      modelId: modelId,
    );
    final entries = _readEntries();
    final nowUtc = _now().toUtc();
    for (final entry in entries) {
      if (entry['key'] == key) {
        final savedAt = DateTime.tryParse(entry['savedAt'] as String? ?? '');
        if (savedAt != null && nowUtc.difference(savedAt) <= ttl) {
          return entry['response'] as String?;
        }
      }
    }
    return null;
  }

  Future<void> store({
    required String prompt,
    required String response,
    String systemPrompt = '',
    String modelId = 'default',
  }) async {
    if (response.trim().isEmpty) return;
    final key = computeKey(
      prompt: prompt,
      systemPrompt: systemPrompt,
      modelId: modelId,
    );
    final entries = _readEntries()..removeWhere((item) => item['key'] == key);
    entries.insert(0, <String, dynamic>{
      'key': key,
      'response': response,
      'savedAt': _now().toUtc().toIso8601String(),
    });
    if (entries.length > maxEntries) {
      entries.removeRange(maxEntries, entries.length);
    }
    await _prefs.setString(_kCachePrefsKey, jsonEncode(entries));
  }

  Future<void> clear() => _prefs.remove(_kCachePrefsKey);

  List<Map<String, dynamic>> _readEntries() {
    final raw = _prefs.getString(_kCachePrefsKey);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().toList(growable: true);
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }
}
