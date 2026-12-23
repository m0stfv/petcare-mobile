import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleController extends Notifier<Locale> {
  static const _key = 'petcare_language';
  bool _changed = false;

  @override
  Locale build() {
    _restoreLanguage();
    return const Locale('en');
  }

  Future<void> _restoreLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final language = prefs.getString(_key);

    if (!_changed && (language == 'ar' || language == 'en')) {
      state = Locale(language!);
    }
  }

  Future<void> setLanguage(String language) async {
    if (language != 'en' && language != 'ar') return;

    _changed = true;
    state = Locale(language);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, language);
  }

  Future<void> toggleLanguage() async {
    await setLanguage(
      state.languageCode == 'en' ? 'ar' : 'en',
    );
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);
