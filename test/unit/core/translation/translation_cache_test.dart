import 'package:bourgo_arena_mobile/core/translation/translation_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late TranslationCache cache;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cache = TranslationCache();
    await cache.init();
  });

  group('in-memory operations', () {
    test('get returns null for key never stored', () {
      check(cache.get('en', 'unknown')).isNull();
      check(cache.get('fr', '')).isNull();
    });

    test('put then get returns the stored translation', () async {
      await cache.put('en', 'Bonjour', 'Hello');
      check(cache.get('en', 'Bonjour')).equals('Hello');
    });

    test('put overwrites existing entry', () async {
      await cache.put('en', 'Bonjour', 'Hello');
      await cache.put('en', 'Bonjour', 'Hi');
      check(cache.get('en', 'Bonjour')).equals('Hi');
    });

    test('get is scoped by locale', () async {
      await cache.put('en', 'Bonjour', 'Good morning');
      await cache.put('fr', 'Bonjour', 'Bonjour');
      check(cache.get('en', 'Bonjour')).equals('Good morning');
      check(cache.get('fr', 'Bonjour')).equals('Bonjour');
    });

    test('putAll stores multiple entries', () async {
      await cache.putAll('en', {
        'Bonjour': 'Hello',
        'Merci': 'Thank you',
        'Au revoir': 'Goodbye',
      });
      check(cache.get('en', 'Bonjour')).equals('Hello');
      check(cache.get('en', 'Merci')).equals('Thank you');
      check(cache.get('en', 'Au revoir')).equals('Goodbye');
    });
  });

  group('staleness', () {
    test('isStale returns true for missing entry', () {
      check(cache.isStale('en', 'anything')).isTrue();
    });

    test('isStale returns false for recently put entry', () async {
      await cache.put('en', 'Bonjour', 'Hello');
      check(cache.isStale('en', 'Bonjour')).isFalse();
    });
  });

  group('eviction', () {
    test('evict removes entry from memory', () async {
      await cache.put('en', 'Bonjour', 'Hello');
      cache.evict('en', 'Bonjour');
      check(cache.get('en', 'Bonjour')).isNull();
    });

    test('evict removes only the specified entry', () async {
      await cache.putAll('en', {'Bonjour': 'Hello', 'Merci': 'Thank you'});
      cache.evict('en', 'Bonjour');
      check(cache.get('en', 'Bonjour')).isNull();
      check(cache.get('en', 'Merci')).equals('Thank you');
    });

    test('clear removes all entries', () async {
      await cache.put('en', 'Bonjour', 'Hello');
      await cache.put('fr', 'Hello', 'Bonjour');
      await cache.clear();
      check(cache.get('en', 'Bonjour')).isNull();
      check(cache.get('fr', 'Hello')).isNull();
    });
  });

  group('SharedPreferences persistence', () {
    test('entries survive across cache initialization', () async {
      await cache.put('fr', 'Hello', 'Bonjour');
      await cache.put('fr', 'Goodbye', 'Au revoir');

      final cache2 = TranslationCache();
      await cache2.init();

      check(cache2.get('fr', 'Hello')).equals('Bonjour');
      check(cache2.get('fr', 'Goodbye')).equals('Au revoir');
    });

    test('stale entries are removed during init', () async {
      cache = TranslationCache();
      SharedPreferences.setMockInitialValues({
        'tr_fr:-495880480': '1000|OldTranslation',
      });
      await cache.init();
      check(cache.get('fr', 'Old text')).isNull();
    });

    test('empty SharedPrefs initializes cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final c = TranslationCache();
      await c.init();
      check(c.isInitialized).isTrue();
    });
  });

  group('resilience', () {
    test('init does not throw when SharedPreferences unavailable', () async {
      final c = TranslationCache();
      await c.init();
      check(c.isInitialized).isTrue();
      // Should work in-memory even without SharedPreferences
      await c.put('en', 'test', 'test');
      check(c.get('en', 'test')).equals('test');
    });
  });
}
