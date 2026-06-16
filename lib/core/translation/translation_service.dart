import 'dart:developer' as developer;
import 'package:bourgo_arena_mobile/core/translation/translation_cache.dart';
import 'package:dio/dio.dart';

class TranslationService {
  static const _baseUrl = 'https://api-free.deepl.com/v2/translate';
  static const _maxBatchSize = 50;
  static const _maxRetries = 2;

  final TranslationCache _cache;
  final String _apiKey;
  final Dio _dio;

  TranslationService({
    required TranslationCache cache,
    required String apiKey,
    Dio? dio,
  })  : _cache = cache,
        _apiKey = apiKey,
        _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
            ));

  String? cached(String targetLocale, String sourceText) {
    return _cache.get(targetLocale, sourceText);
  }

  Future<String> translate(String text, String targetLocale) async {
    if (text.isEmpty) return text;

    final cached = _cache.get(targetLocale, text);
    if (cached != null && !_cache.isStale(targetLocale, text)) {
      return cached;
    }

    try {
      final results = await _callApi([text], targetLocale);
      final result = results[0];
      await _cache.put(targetLocale, text, result);
      return result;
    } catch (e) {
      developer.log('Translation failed: $e', name: 'TranslationService');
      return text;
    }
  }

  Future<List<String>> translateBatch(
    List<String> texts,
    String targetLocale,
  ) async {
    if (texts.isEmpty) return [];
    if (texts.length == 1) {
      return [await translate(texts[0], targetLocale)];
    }

    final result = List<String>.filled(texts.length, '');

    final uncachedIndices = <int>[];
    final uncachedTexts = <String>[];

    for (var i = 0; i < texts.length; i++) {
      final text = texts[i];
      if (text.isEmpty) {
        result[i] = text;
        continue;
      }
      final cached = _cache.get(targetLocale, text);
      if (cached != null && !_cache.isStale(targetLocale, text)) {
        result[i] = cached;
      } else {
        uncachedIndices.add(i);
        uncachedTexts.add(text);
      }
    }

    if (uncachedTexts.isEmpty) return result;

    try {
      final batches = _splitIntoBatches(uncachedTexts);
      var batchOffset = 0;

      for (final batch in batches) {
        final translated = await _callApi(batch, targetLocale);
        for (var j = 0; j < translated.length; j++) {
          final originalIdx = uncachedIndices[batchOffset + j];
          final original = texts[originalIdx];
          result[originalIdx] = translated[j];
          await _cache.put(targetLocale, original, translated[j]);
        }
        batchOffset += batch.length;
      }
    } catch (e) {
      developer.log('Batch translation failed: $e', name: 'TranslationService');
      for (final idx in uncachedIndices) {
        if (result[idx].isEmpty) {
          result[idx] = texts[idx];
        }
      }
    }

    return result;
  }

  List<List<String>> _splitIntoBatches(List<String> texts) {
    final batches = <List<String>>[];
    for (var i = 0; i < texts.length; i += _maxBatchSize) {
      final end = (i + _maxBatchSize > texts.length)
          ? texts.length
          : i + _maxBatchSize;
      batches.add(texts.sublist(i, end));
    }
    return batches;
  }

  Future<List<String>> _callApi(List<String> texts, String targetLocale) async {
    var retries = 0;
    while (true) {
      try {
        final response = await _dio.post(
          _baseUrl,
          data: {
            'text': texts,
            'target_lang': targetLocale.toUpperCase(),
          },
          options: Options(
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'DeepL-Auth-Key $_apiKey',
            },
          ),
        );

        final translations = response.data['translations'] as List;
        return translations
            .map<String>((t) => t['text'] as String)
            .toList();
      } on DioException {
        retries++;
        if (retries > _maxRetries) rethrow;
        await Future.delayed(Duration(seconds: retries));
      }
    }
  }

  void dispose() {
    _dio.close();
  }
}
