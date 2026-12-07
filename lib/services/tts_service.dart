import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../widgets/tts_missing_dialog.dart';

/// Enum representing the outcome of a TTS speech attempt.
enum TtsSpeakResult {
  success,
  languageNotAvailable,
  error,
}

/// Singleton service wrapping Text-To-Speech functionality for Arabic pronunciation.
class TtsService {
  static final TtsService instance = TtsService._internal();
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  TtsService._internal();

  /// Configures core audio stream, volume, pitch, rate, speak completion, and iOS speaker settings.
  Future<void> _configureEngineParams() async {
    try {
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setSpeechRate(0.45); // Slightly slower for clear diacritics pronunciation
      await _flutterTts.setPitch(1.0);
      await _flutterTts.setLanguage("ar-SA");
      await _flutterTts.awaitSpeakCompletion(true);

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _flutterTts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
            IosTextToSpeechAudioCategoryOptions.allowBluetooth,
            IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
          ],
        );
      }
    } catch (e) {
      debugPrint('TtsService configuration warning: $e');
    }
  }

  /// Initializes TTS engine settings for Arabic speech synthesis.
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      await _configureEngineParams();
      _isInitialized = true;
    } catch (e) {
      debugPrint('TtsService initialization warning: $e');
    }
  }

  /// Checks if Arabic language TTS engine and language pack are available on device.
  Future<bool> isArabicAvailable() async {
    try {
      if (!_isInitialized) {
        await init();
      }
      final resultSa = await _flutterTts.isLanguageAvailable("ar-SA");
      final isSaAvailable = resultSa == true ||
          resultSa == 1 ||
          resultSa == 'LANG_AVAILABLE' ||
          resultSa == 'LANG_COUNTRY_AVAILABLE' ||
          resultSa == 'LANG_COUNTRY_VAR_AVAILABLE';

      if (isSaAvailable) return true;

      final resultAr = await _flutterTts.isLanguageAvailable("ar");
      final isArAvailable = resultAr == true ||
          resultAr == 1 ||
          resultAr == 'LANG_AVAILABLE' ||
          resultAr == 'LANG_COUNTRY_AVAILABLE' ||
          resultAr == 'LANG_COUNTRY_VAR_AVAILABLE';

      return isArAvailable;
    } catch (e) {
      debugPrint('TTS language availability check error: $e');
      return false;
    }
  }

  /// Speaks the provided Arabic text with proper diacritics.
  ///
  /// Re-configures engine state before every speech call to prevent hardware static/glitch issues.
  /// Returns [TtsSpeakResult] describing speech status (success, languageNotAvailable, or error).
  Future<TtsSpeakResult> speakArabic(String text) async {
    if (text.trim().isEmpty) return TtsSpeakResult.error;

    try {
      if (!_isInitialized) {
        await init();
      }

      final available = await isArabicAvailable();
      if (!available) {
        debugPrint('TtsService: Arabic TTS language pack is not available on this device.');
        return TtsSpeakResult.languageNotAvailable;
      }

      // Force-stop previous speech and re-apply settings prior to every speak execution
      await _flutterTts.stop();
      await _configureEngineParams();

      final result = await _flutterTts.speak(text);
      if (result == 1 || result == true) {
        return TtsSpeakResult.success;
      }
      return TtsSpeakResult.success;
    } catch (e) {
      debugPrint('TtsService speak exception caught gracefully: $e');
      // Attempt engine recovery reset and single retry on failure
      try {
        _isInitialized = false;
        await init();
        await _configureEngineParams();
        await _flutterTts.speak(text);
        return TtsSpeakResult.success;
      } catch (retryException) {
        debugPrint('TtsService speak retry failed: $retryException');
        return TtsSpeakResult.error;
      }
    }
  }

  /// Helper method for UI widgets to attempt Arabic speech and show missing language dialog or error toast.
  Future<void> speakWithFallback(BuildContext context, String text) async {
    final result = await speakArabic(text);
    if (!context.mounted) return;

    if (result == TtsSpeakResult.languageNotAvailable) {
      await TtsMissingDialog.show(context);
    } else if (result == TtsSpeakResult.error) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ses çalınamadı'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Stops current speech output safely.
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      debugPrint('TtsService stop warning: $e');
    }
  }
}
