import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Lecture des sons de réussite / d'erreur avec just_audio (comme au TP3).
class SoundService {
  static final AudioPlayer _player = AudioPlayer();

  static Future<void> _play(String asset) async {
    try {
      await _player.stop();
      await _player.setAsset(asset);
      _player.play(); // pas de await : play() se termine à la fin du son
    } catch (e) {
      debugPrint('Erreur audio : $e');
    }
  }

  static Future<void> success() => _play('assets/sounds/success.wav');

  static Future<void> error() => _play('assets/sounds/error.wav');
}
