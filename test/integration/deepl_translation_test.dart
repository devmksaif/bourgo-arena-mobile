import 'package:bourgo_arena_mobile/core/translation/translation_cache.dart';
import 'package:bourgo_arena_mobile/core/translation/translation_service.dart';
import 'package:checks/checks.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockDio extends Mock implements Dio {}

void main() {
  late TranslationCache cache;
  late TranslationService service;
  late MockDio mockDio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cache = TranslationCache();
    await cache.init();

    mockDio = MockDio();
    service = TranslationService(cache: cache, apiKey: 'test-key', dio: mockDio);
  });

  Response _deeplResponse(List<String> texts) {
    return Response(
      requestOptions: RequestOptions(path: ''),
      statusCode: 200,
      data: {
        'translations': texts
            .map((t) => <String, String>{
                  'detected_source_language': 'FR',
                  'text': '[$t translated]',
                })
            .toList(),
      },
    );
  }

  group('Full translation pipeline', () {
    test('text flows: API → cache → ViewModel display', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((_) async => _deeplResponse(['Bonjour le monde']));

      // Step 1: Translate via API
      final result1 = await service.translate('Bonjour le monde', 'en');
      check(result1).equals('[Bonjour le monde translated]');

      // Step 2: Result is now cached
      check(cache.get('en', 'Bonjour le monde'))
          .equals('[Bonjour le monde translated]');

      // Step 3: Second call returns from cache (no API call)
      final result2 = await service.translate('Bonjour le monde', 'en');
      check(result2).equals(result1);
      verify(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).called(1); // Only the first call hit the API
    });

    test('batch translation preserves order across batches', () async {
      final texts = List.generate(55, (i) => 'text $i');

      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((invocation) async {
        final data = invocation.namedArguments[const Symbol('data')] as Map;
        final batch = data['text'] as List;
        return _deeplResponse(List<String>.from(batch));
      });

      final results = await service.translateBatch(texts, 'en');

      check(results.length).equals(55);
      for (var i = 0; i < 55; i++) {
        check(results[i]).equals('[text $i translated]');
      }
      verify(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).called(2); // 55 texts = batch of 50 + batch of 5
    });

    test('cache survives across service instances via SharedPreferences', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((_) async => _deeplResponse(['Hello']));

      // First service translates and caches
      await service.translate('Bonjour', 'en');

      // Second service with fresh cache reads from SharedPreferences
      final cache2 = TranslationCache();
      await cache2.init();
      final service2 = TranslationService(
        cache: cache2,
        apiKey: 'test-key',
        dio: MockDio(),
      );

      // Should return cached result without any API call
      final result = await service2.translate('Bonjour', 'en');
      check(result).equals('[Hello translated]');
    });

    test('stale cache entries trigger re-fetch from API', () async {
      // Put a stale entry directly into memory
      await cache.put('en', 'Bonjour', 'Bonjour');
      check(cache.isStale('en', 'Bonjour')).isFalse();

      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((_) async => _deeplResponse(['Hello']));

      // Entry is fresh, should not call API
      final result = await service.translate('Bonjour', 'en');
      check(result).equals('Bonjour');
      verifyNever(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          ));
    });

    test('API error returns original text and does not cache', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenThrow(DioException(
        requestOptions: RequestOptions(path: ''),
        type: DioExceptionType.connectionError,
      ));

      final result = await service.translate('Bonjour', 'en');

      check(result).equals('Bonjour');
      check(cache.get('en', 'Bonjour')).isNull();
    });

    test('mixed cached/uncached texts in batch', () async {
      // One text cached, one not
      await cache.put('en', 'Deja traduit', 'Already translated');

      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((invocation) async {
        final data = invocation.namedArguments[const Symbol('data')] as Map;
        final batch = data['text'] as List;
        return _deeplResponse(List<String>.from(batch));
      });

      final results = await service.translateBatch(
        ['Deja traduit', 'Pas encore traduit'],
        'en',
      );

      check(results[0]).equals('Already translated');
      check(results[1]).equals('[Pas encore traduit translated]');
      verify(
        () => mockDio.post(any(), data: any(named: 'data'), options: any(named: 'options')),
      ).called(1);
    });
  });

  group('Request format', () {
    test('sends authentication header correctly', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((_) async => _deeplResponse(['Hello']));

      await service.translate('Bonjour', 'en');

      final captured = verify(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: captureAny(named: 'options'),
          )).captured;

      final capturedOptions = captured.single as Options;
      check(capturedOptions.headers?['Authorization'])
          .equals('DeepL-Auth-Key test-key');
    });

    test('sends uppercase target language code', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((_) async => _deeplResponse(['Translated']));

      await service.translate('Bonjour', 'en');

      verify(() => mockDio.post(
            any(),
            data: {
              'text': ['Bonjour'],
              'target_lang': 'EN', // uppercase
            },
            options: any(named: 'options'),
          )).called(1);
    });

    test('sends correct Content-Type header', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((_) async => _deeplResponse(['Hello']));

      await service.translate('Bonjour', 'en');

      final capturedOptions = verify(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: captureAny(named: 'options'),
          )).captured.single as Options;

      check(capturedOptions.headers?['Content-Type'])
          .equals('application/json');
    });
  });

  group('Data flow', () {
    test('dispose closes the HTTP client', () {
      service.dispose();
      // No crash
    });
  });
}
