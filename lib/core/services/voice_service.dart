import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';

final voiceServiceProvider = Provider<VoiceService>((ref) => VoiceService());

class VoiceService {
  final AudioRecorder _recorder = AudioRecorder();
  final FlutterTts _tts = FlutterTts();
  final Dio _dio = Dio();

  static const String _whisperUrl =
      'https://cajztspepgxqavasgqbp.supabase.co/functions/v1/whisper-transcribe';
  static const String _supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  bool _isListening = false;
  bool _speaking = false;

  bool get isListening => _isListening;

  Future<void> initialize() async {
    await _tts.setLanguage('fr-FR');
    await _tts.setSpeechRate(0.8);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  // ─── Whisper STT ───────────────────────────────────────────────────────────

  Future<void> startListening({
    required void Function(String text) onResult,
    required void Function() onDone,
    String language = 'fr-FR',
  }) async {
    if (_isListening) return;

    try {
      _isListening = true;
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.opus,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: '',
      );
    } catch (e) {
      _isListening = false;
      debugPrint('Mic error: $e');
    }
  }

  Future<void> stopListening({
    required void Function(String text) onResult,
    required void Function() onDone,
  }) async {
    if (!_isListening) return;
    _isListening = false;

    try {
      final path = await _recorder.stop();

      Uint8List? audioBytes;

      if (path != null && path.isNotEmpty) {
        // Web returns a blob URL, mobile returns a file path
        if (kIsWeb || path.startsWith('blob:')) {
          final response = await http.get(Uri.parse(path));
          audioBytes = response.bodyBytes;
        } else {
          audioBytes = await _readFile(path);
        }
      }

      if (audioBytes == null || audioBytes.isEmpty) {
        onDone();
        return;
      }

      final base64Audio = base64Encode(audioBytes);

      final response = await _dio.post(
        _whisperUrl,
        options: Options(headers: {
          'Authorization': 'Bearer $_supabaseAnonKey',
          'Content-Type': 'application/json',
        }),
        data: jsonEncode({
          'audioBase64': base64Audio,
          'mimeType': 'audio/webm',
        }),
      );

      final text = response.data['text'] as String? ?? '';
      if (text.isNotEmpty) onResult(text);
    } catch (e) {
      debugPrint('Whisper error: $e');
    } finally {
      onDone();
    }
  }

  Future<Uint8List?> _readFile(String path) async {
    try {
      final response = await http.get(Uri.parse('file://$path'));
      return response.bodyBytes;
    } catch (_) {
      return null;
    }
  }

  Future<void> cancelListening() async {
    _isListening = false;
    await _recorder.cancel();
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
    _recorder.cancel();
    _tts.stop();
  }
}
