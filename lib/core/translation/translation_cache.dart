import 'dart:developer' as developer;
import 'package:shared_preferences/shared_preferences.dart';

class TranslationCache {
  static const _keyPrefix = 'tr_';
  static const _ttl = Duration(days: 30);
  static const _maxEntries = 1000;

  SharedPreferences? _prefs;
  final Map<String, String> _memory = {};
  final Map<String, int> _timestamps = {};
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _prefs = await SharedPreferences.getInstance();
      _loadFromPrefs();
    } catch (e) {
      developer.log('TranslationCache init failed: $e', name: 'TranslationCache');
    }
  }

  void _loadFromPrefs() {
    if (_prefs == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final keys = _prefs!.getKeys().where((k) => k.startsWith(_keyPrefix));
    for (final key in keys) {
      final entry = _prefs!.getString(key);
      if (entry == null) continue;
      try {
        final parts = entry.split('|');
        if (parts.length != 2) continue;
        final timestamp = int.tryParse(parts[0]);
        if (timestamp == null) continue;
        if (now - timestamp > _ttl.inMilliseconds) {
          _prefs!.remove(key);
          continue;
        }
        final translated = parts[1];
        _memory[key.replaceFirst(_keyPrefix, '')] = translated;
        _timestamps[key.replaceFirst(_keyPrefix, '')] = timestamp;
      } catch (e) {
        developer.log(
          'TranslationCache parse error for key $key: $e',
          name: 'TranslationCache',
        );
      }
    }
  }

  String _buildKey(String targetLocale, String sourceText) {
    // Use the full source text directly in the key instead of hashCode,
    // because hashCode is not guaranteed stable across Dart runs.
    return '$targetLocale:$sourceText';
  }

  String? get(String targetLocale, String sourceText) {
    final key = _buildKey(targetLocale, sourceText);
    return _memory[key];
  }

  Future<void> put(String targetLocale, String sourceText, String translated) async {
    final key = _buildKey(targetLocale, sourceText);
    _memory[key] = translated;
    final ts = DateTime.now().millisecondsSinceEpoch;
    _timestamps[key] = ts;

    // Evict oldest entry if we exceed the max cache size
    if (_memory.length > _maxEntries) {
      _evictOldest();
    }

    try {
      await _prefs?.setString('$_keyPrefix$key', '$ts|$translated');
    } catch (e) {
      developer.log(
        'TranslationCache put failed for key $key: $e',
        name: 'TranslationCache',
      );
    }
  }

  void _evictOldest() {
    String? oldestKey;
    int oldestTs = DateTime.now().millisecondsSinceEpoch;
    for (final entry in _timestamps.entries) {
      if (entry.value < oldestTs) {
        oldestTs = entry.value;
        oldestKey = entry.key;
      }
    }
    if (oldestKey != null) {
      _memory.remove(oldestKey);
      _timestamps.remove(oldestKey);
      _prefs?.remove('$_keyPrefix$oldestKey');
    }
  }

  Future<void> putAll(String targetLocale, Map<String, String> texts) async {
    for (final entry in texts.entries) {
      await put(targetLocale, entry.key, entry.value);
    }
  }

  bool isStale(String targetLocale, String sourceText) {
    final key = _buildKey(targetLocale, sourceText);
    final timestamp = _timestamps[key];
    if (timestamp == null) return true;
    final age = DateTime.now().millisecondsSinceEpoch - timestamp;
    return age > _ttl.inMilliseconds;
  }

  void evict(String targetLocale, String sourceText) {
    final key = _buildKey(targetLocale, sourceText);
    _memory.remove(key);
    _timestamps.remove(key);
    _prefs?.remove('$_keyPrefix$key');
  }

  Future<void> clear() async {
    _memory.clear();
    _timestamps.clear();
    final keys = _prefs?.getKeys().where((k) => k.startsWith(_keyPrefix));
    if (keys != null) {
      for (final key in keys) {
        _prefs?.remove(key);
      }
    }
  }

  bool get isInitialized => _initialized;
}
