import 'dart:async';
import 'package:audioplayers/audioplayers.dart';

class OrderAlarmService {
  static Timer? _timer;
  static final AudioPlayer _audioPlayer = AudioPlayer();

  // 🔊 Start repeating alarm
  static void startAlarm() {
    stopAlarm(); // prevent duplicates

    _playSound(); // play immediately

    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _playSound();
    });
  }

  // 🔥 STRONG SOUND PLAY
  static Future<void> _playSound() async {
    try {
      // Stop any existing sound
      await _audioPlayer.stop();

      // Ensure full volume
      await _audioPlayer.setVolume(1.0);

      // 🔁 IMPORTANT: loop continuously until stopped
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);

      // 🔊 Play custom alarm
      await _audioPlayer.play(
        AssetSource('audio/alarm.wav'),
      );
    } catch (e) {
      print("❌ Error playing audio: $e");
    }
  }

  // 🛑 Stop alarm (call when order accepted)
  static void stopAlarm() {
    _timer?.cancel();
    _timer = null;

    _audioPlayer.stop();
    _audioPlayer.release();
  }
}