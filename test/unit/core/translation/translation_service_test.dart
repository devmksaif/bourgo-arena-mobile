import 'package:bourgo_arena_mobile/core/translation/translation_cache.dart';
import 'package:bourgo_arena_mobile/core/translation/translation_service.dart';
import 'package:checks/checks.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockDio extends Mock implements Dio {}

class MockDioException extends Mock implements DioException {
  @override
  DioExceptionType get type => DioExceptionType.connectionError;

  @override
  String get message => 'Mock connection error';
}

void main() {
  late TranslationCache cache;
  late TranslationService service;
  late MockDio mockDio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cache = TranslationCache();
    await cache.init();
    mockDio = MockDio();
    service = TranslationService(
      cache: cache,
      apiKey: 'test-key',
      dio: mockDio,
    );
  });

  Response _mockResponse(List<String> texts) {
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

  group('translate()', () {
    test('returns original text for empty input', () async {
      check(await service.translate('', 'en')).equals('');
      verifyNever(() => mockDio.post(any(), data: any(named: 'data')));
    });

    test('returns cached value without calling API', () async {
      await cache.put('en', 'Bonjour', 'Hello');

      final result = await service.translate('Bonjour', 'en');

      check(result).equals('Hello');
      verifyNever(() => mockDio.post(any(), data: any(named: 'data')));
    });

    test('translates via API and caches result', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((_) async => _mockResponse(['Bonjour le monde']));

      final result = await service.translate('Bonjour le monde', 'en');

      check(result).equals('[Bonjour le monde translated]');
      check(cache.get('en', 'Bonjour le monde'))
          .equals('[Bonjour le monde translated]');
    });

    test('returns original text on API error (fail-open)', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenThrow(MockDioException());

      final result = await service.translate('Bonjour', 'en');

      check(result).equals('Bonjour');
    });

    test('sends correct DeepL request format', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((_) async => _mockResponse(['Hello']));

      await service.translate('Bonjour', 'en');

      verify(() => mockDio.post(
            'https://api-free.deepl.com/v2/translate',
            data: {
              'text': ['Bonjour'],
              'target_lang': 'EN',
            },
            options: any(
              named: 'options',
              that: isA<Options>().having(
                (o) => o.headers?['Authorization'],
                'auth header',
                'DeepL-Auth-Key test-key',
              ),
            ),
          )).called(1);
    });
  });

  group('translateBatch()', () {
    test('returns empty list for empty input', () async {
      check(await service.translateBatch([], 'en')).isEmpty();
    });

    test('delegates single text to translate()', () async {
      await cache.put('en', 'Bonjour', 'Hello');

      final result = await service.translateBatch(['Bonjour'], 'en');

      check(result).single.equals('Hello');
      verifyNever(() => mockDio.post(any(), data: any(named: 'data')));
    });

    test('returns cached + API results in correct order', () async {
      await cache.put('en', 'Bonjour', 'Hello');
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((invocation) async {
        final data = invocation.namedArguments[const Symbol('data')] as Map;
        final batch = data['text'] as List;
        return _mockResponse(List<String>.from(batch));
      });

      final result = await service.translateBatch(['Bonjour', 'Au revoir'], 'en');

      check(result).deepEquals(['Hello', '[Au revoir translated]']);
    });

    test('splits into batches when exceeding max batch size', () async {
      final texts = List.generate(60, (i) => 'text $i');
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((invocation) async {
        final data = invocation.namedArguments[const Symbol('data')] as Map;
        final batch = data['text'] as List;
        return _mockResponse(List<String>.from(batch));
      });

      final result = await service.translateBatch(texts, 'en');

      check(result.length).equals(60);
      for (var i = 0; i < 60; i++) {
        check(result[i]).equals('[text $i translated]');
      }
      verify(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).called(2);
    });

    test('returns originals on API error (fail-open)', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenThrow(MockDioException());

      final result = await service.translateBatch(['Bonjour', 'Merci'], 'en');

      check(result).deepEquals(['Bonjour', 'Merci']);
    });
  });

  group('cached()', () {
    test('returns null for uncached text', () {
      check(service.cached('en', 'unknown')).isNull();
    });

    test('returns cached translation', () async {
      await cache.put('en', 'Bonjour', 'Hello');
      check(service.cached('en', 'Bonjour')).equals('Hello');
    });
  });
}
