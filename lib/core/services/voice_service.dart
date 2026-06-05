import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

final voiceServiceProvider = Provider<VoiceService>((ref) => VoiceService());

class VoiceService {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isListening = false;
  bool _speaking = false;
  bool _speechAvailable = false;

  bool get isListening => _isListening;

  Future<void> initialize() async {
    _speechAvailable = await _speech.initialize(
      onError: (error) => debugPrint('STT error: $error'),
      onStatus: (status) => debugPrint('STT status: $status'),
    );

    await _tts.setLanguage('fr-FR');
    await _tts.setSpeechRate(0.8);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  // ─── Speech to Text (Web Speech API — multilingual) ───────────────────────

  Future<void> startListening({
    required void Function(String text) onResult,
    required void Function() onDone,
    String localeId = 'fr-FR',
  }) async {
    if (_isListening) return;
    if (!_speechAvailable) {
      _speechAvailable = await _speech.initialize();
    }
    if (!_speechAvailable) {
      debugPrint('STT not available on this device');
      onDone();
      return;
    }

    _isListening = true;

    bool _doneFired = false; // garde anti-double

    await _speech.listen(
      onResult: (result) {
        if (result.recognizedWords.isNotEmpty) {
          onResult(result.recognizedWords);
        }
        if (result.finalResult && !_doneFired) {
          _doneFired = true;
          _isListening = false;
          _speech.cancel(); // arrête immédiatement le micro
          onDone();
        }
      },
      localeId: localeId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      cancelOnError: true,
      partialResults: true,
    );
  }

  Future<void> stopListening({
    required void Function(String text) onResult,
    required void Function() onDone,
  }) async {
    if (!_isListening) return;
    _isListening = false;
    await _speech.stop();
    onDone();
  }

  Future<void> cancelListening() async {
    _isListening = false;
    await _speech.cancel();
  }

  // ─── Text to Speech ────────────────────────────────────────────────────────

  Future<void> speak(String text, {String language = 'fr', bool isArabic = false}) async {
    await _tts.stop();

    final lang = isArabic
        ? 'ar-SA'
        : switch (language) {
            'en' => 'en-US',
            'ar' || 'darija' => 'ar-MA',
            _ => 'fr-FR',
          };

    await _tts.setLanguage(lang);
    await _tts.setSpeechRate(isArabic ? 0.7 : 0.8);
    _speaking = true;
    await _tts.speak(text);
    _speaking = false;
  }

  Future<void> speakVerse(String arabicText) async {
    await _tts.stop();
    await _tts.setLanguage('ar-SA');
    await _tts.setSpeechRate(0.6);
    await _tts.setPitch(1.1);
    _speaking = true;
    await _tts.speak(arabicText);
    _speaking = false;
  }

  Future<void> stopSpeaking() async {
    _speaking = false;
    await _tts.stop();
  }

  Future<bool> get isSpeaking async => _speaking;

  void dispose() {
    _speech.cancel();
    _tts.stop();
  }
}
