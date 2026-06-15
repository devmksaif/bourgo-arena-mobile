import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/translation/translation_service.dart';
import 'package:bourgo_arena_mobile/domain/usecases/settings/get_locale_use_case.dart';
import 'package:flutter/material.dart';

mixin Translatable on ChangeNotifier {
  final Map<String, String> _translations = {};

  String tr(String text) {
    if (text.isEmpty) return text;
    return _translations[text] ?? text;
  }

  Future<void> translateFields(List<String> texts) async {
    if (texts.isEmpty) return;
    try {
      final service = locator<TranslationService>();
      final localeResult = await locator<GetLocaleUseCase>().call();
      final locale = _resolveLocale(localeResult);
      final results = await service.translateBatch(texts, locale);
      for (var i = 0; i < texts.length; i++) {
        if (texts[i].isNotEmpty) {
          _translations[texts[i]] = results[i];
        }
      }
    } catch (_) {
      return;
    }
    if (hasListeners) {
      notifyListeners();
    }
  }

  String _resolveLocale(result) {
    return result.when(
      success: (locale) => locale.languageCode,
      failure: (_) => 'fr',
    );
  }
}
