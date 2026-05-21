import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';

final voiceServiceProvider = Provider<VoiceService>((ref) => VoiceService());

class VoiceService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _sttAvailable = false;
  bool _isListening = false;

  bool get isListening => _isListening;

  // ─── Initialisation ────────────────────────────────────────────────────────

  Future<void> initialize() async {
    _sttAvailable = await _stt.initialize(
      onError: (error) => debugPrint('STT Error: $error'),
      onStatus: (status) => debugPrint('STT Status: $status'),
    );

    await _tts.setLanguage('fr-FR');
    await _tts.setSpeechRate(0.8);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  // ─── Speech to Text ────────────────────────────────────────────────────────

  Future<bool> requestMicPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<void> startListening({
    required void Function(String text) onResult,
    required void Function() onDone,
    String language = 'fr-FR',
  }) async {
    if (!_sttAvailable) return;

    final hasPermission = await requestMicPermission();
    if (!hasPermission) return;

    _isListening = true;

    // Support multilingual
    final locale = _getLocale(language);

    await _stt.listen(
      onResult: (result) {
        onResult(result.recognizedWords);
        if (result.finalResult) {
          _isListening = false;
          onDone();
        }
      },
      localeId: locale,
      listenMode: ListenMode.confirmation,
      pauseFor: const Duration(seconds: 3),
      cancelOnError: true,
    );
  }

  Future<void> stopListening() async {
    _isListening = false;
    await _stt.stop();
  }

  String _getLocale(String language) {
    return switch (language) {
      'ar' || 'darija' => 'ar-MA', // Arabe Maroc
      'en' => 'en-US',
      _ => 'fr-FR',
    };
  }

  // ─── Text to Speech ────────────────────────────────────────────────────────

  Future<void> speak(
    String text, {
    String language = 'fr',
    bool isArabic = false,
  }) async {
    await _tts.stop();

    if (isArabic) {
      await _tts.setLanguage('ar-SA');
      await _tts.setSpeechRate(0.7); // Plus lent pour l'arabe
    } else {
      final lang = switch (language) {
        'en' => 'en-US',
        'ar' || 'darija' => 'ar-SA',
        _ => 'fr-FR',
      };
      await _tts.setLanguage(lang);
      await _tts.setSpeechRate(0.8);
    }

    await _tts.speak(text);
  }

  Future<void> speakVerse(String arabicText) async {
    await _tts.stop();
    await _tts.setLanguage('ar-SA');
    await _tts.setSpeechRate(0.6);
    await _tts.setPitch(1.1);
    await _tts.speak(arabicText);
  }

  Future<void> stopSpeaking() async {
    await _tts.stop();
  }

  Future<bool> get isSpeaking async {
    return await _tts.isSpeaking ?? false;
  }

  void dispose() {
    _stt.cancel();
    _tts.stop();
  }
}
