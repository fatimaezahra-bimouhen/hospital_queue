
import 'package:flutter_tts/flutter_tts.dart';

class VoiceService {
  VoiceService._();

  static final VoiceService instance = VoiceService._();

  final FlutterTts _tts = FlutterTts();

  bool _initialized = false;
  String _currentLanguage = '';

  Future<void> initialize({String language = 'ar'}) async {
    final selectedLanguage = language == 'fr' ? 'fr-FR' : 'ar-MA';

    if (_initialized && _currentLanguage == selectedLanguage) return;

    try {
      final available = await _tts.isLanguageAvailable(selectedLanguage);

      if (available == true) {
        await _tts.setLanguage(selectedLanguage);
      } else if (language == 'fr') {
        await _tts.setLanguage('fr-FR');
      } else {
        await _tts.setLanguage('ar-SA');
      }
    } catch (_) {
      await _tts.setLanguage(language == 'fr' ? 'fr-FR' : 'ar-SA');
    }

    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true);

    _currentLanguage = selectedLanguage;
    _initialized = true;
  }

  Future<void> speak(
      String message, {
        String language = 'ar',
      }) async {
    final text = message.trim();

    if (text.isEmpty) return;

    await initialize(language: language);
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
  }
}
