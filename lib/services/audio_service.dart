import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Singleton service managing UI audio sound effects (SFX) for correct and wrong card matches.
class AudioService {
  static final AudioService instance = AudioService._internal();
  AudioPlayer? _player;

  AudioService._internal();

  /// Plays sound effect for a correct match.
  Future<void> playCorrect() async {
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await _player!.play(AssetSource('sounds/correct.mp3'));
    } catch (e) {
      debugPrint('AudioService playCorrect warning: $e');
    }
  }

  /// Plays sound effect for a wrong match.
  Future<void> playWrong() async {
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await _player!.play(AssetSource('sounds/wrong.mp3'));
    } catch (e) {
      debugPrint('AudioService playWrong warning: $e');
    }
  }

  /// Disposes audio player resources.
  Future<void> dispose() async {
    try {
      await _player?.dispose();
      _player = null;
    } catch (e) {
      debugPrint('AudioService dispose warning: $e');
    }
  }
}
