import 'package:bourgo_arena_mobile/core/base/base_view_model.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/translation/translatable.dart';
import 'package:bourgo_arena_mobile/core/translation/translation_cache.dart';
import 'package:bourgo_arena_mobile/core/translation/translation_service.dart';
import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/domain/usecases/settings/get_locale_use_case.dart';
import 'package:checks/checks.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockTranslationService extends Mock implements TranslationService {}

class MockGetLocaleUseCase extends Mock implements GetLocaleUseCase {}

class _TestViewModel extends ChangeNotifier with Translatable {}

void main() {
  late TranslationCache cache;
  late TranslationService realService;
  late MockGetLocaleUseCase mockGetLocale;
  late MockDio mockDio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cache = TranslationCache();
    await cache.init();

    mockDio = MockDio();
    realService = TranslationService(cache: cache, apiKey: 'test-key', dio: mockDio);

    mockGetLocale = MockGetLocaleUseCase();
    when(() => mockGetLocale()).thenAnswer(
      (_) async => Success(Locale('fr')),
    );

    locator.allowReassignment = true;
    locator.registerSingleton<TranslationService>(realService);
    locator.registerSingleton<GetLocaleUseCase>(mockGetLocale);
  });

  tearDown(() async {
    await locator.reset();
  });

  group('tr()', () {
    test('returns original text when no translations exist', () {
      final vm = _TestViewModel();
      check(vm.tr('Bonjour')).equals('Bonjour');
      check(vm.tr('')).equals('');
    });

    test('returns original for empty string', () {
      final vm = _TestViewModel();
      check(vm.tr('')).equals('');
    });

    test('returns translated text when available', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: {
            'translations': [
              {'detected_source_language': 'FR', 'text': 'Hello'},
            ],
          },
        ),
      );

      final vm = _TestViewModel();
      await vm.translateFields(['Bonjour']);
      check(vm.tr('Bonjour')).equals('Hello');
    });

    test('returns original text when translation not present', () {
      final vm = _TestViewModel();
      check(vm.tr('English text')).equals('English text');
    });
  });

  group('translateFields()', () {
    test('notifies listeners after translation completes', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: {
            'translations': [
              {'detected_source_language': 'FR', 'text': 'Hello'},
              {'detected_source_language': 'FR', 'text': 'Thank you'},
            ],
          },
        ),
      );

      final vm = _TestViewModel();
      int notificationCount = 0;
      vm.addListener(() => notificationCount++);

      await vm.translateFields(['Bonjour', 'Merci']);

      check(vm.tr('Bonjour')).equals('Hello');
      check(vm.tr('Merci')).equals('Thank you');
      check(notificationCount).isGreaterThan(0);
    });

    test('does nothing for empty list', () async {
      final vm = _TestViewModel();
      await vm.translateFields([]);
      check(vm.tr('Bonjour')).equals('Bonjour');
    });

    test('handles API errors gracefully', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenThrow(DioException(
        requestOptions: RequestOptions(path: ''),
        type: DioExceptionType.connectionError,
      ));

      final vm = _TestViewModel();
      await vm.translateFields(['Bonjour']);

      check(vm.tr('Bonjour')).equals('Bonjour');
    });

    test('uses correct locale from GetLocaleUseCase', () async {
      when(() => mockGetLocale()).thenAnswer(
        (_) async => Success(Locale('en')),
      );

      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: {
            'translations': [
              {'detected_source_language': 'EN', 'text': 'Bonjour'},
            ],
          },
        ),
      );

      final vm = _TestViewModel();
      await vm.translateFields(['Hello']);

      verify(() => mockDio.post(
            any(),
            data: {
              'text': ['Hello'],
              'target_lang': 'EN',
            },
            options: any(named: 'options'),
          )).called(1);
    });
  });

  group('resilience when DI not set up', () {
    test('translateFields does not throw when services not registered', () async {
      await locator.reset();
      final vm = _TestViewModel();
      await vm.translateFields(['Bonjour']);
      check(vm.tr('Bonjour')).equals('Bonjour');
    });
  });
}

class MockDio extends Mock implements Dio {}
