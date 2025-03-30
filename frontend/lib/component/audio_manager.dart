import 'package:audioplayers/audioplayers.dart';

class AudioManager {
  static final AudioPlayer _bgmPlayer = AudioPlayer(); // Background music player
  static final AudioPlayer _sfxPlayer = AudioPlayer(); // Sound effects player
 static bool isSoundEnabled = true; // ✅ Sound state
  static bool isMusicEnabled = true; // ✅ Music state
  static Future<void> initialize() async {
    await _preloadSounds();
  }

  // ✅ Sounds pehle se load karke rakhna (taaki lag na ho)
  static Future<void> _preloadSounds() async {
    await _sfxPlayer.setSourceAsset('assets/audio/tap_sound.mp3');
    await _sfxPlayer.setSourceAsset('assets/audio/player_box.mp3');
    await _sfxPlayer.setSourceAsset('assets/audio/computer_box.mp3');
    await _sfxPlayer.setSourceAsset('assets/audio/winner_sound.mp3');
  }

  // ✅ Line Draw Pe Sound
  static void playTapSound() {
    _sfxPlayer.play(AssetSource('assets/audio/tap_sound.mp3'));
  }

  // ✅ Box Complete Pe Sound
  static void playBoxSound(bool isPlayer) {
    _sfxPlayer.play(AssetSource(
      isPlayer ? 'assets/audio/player_box.mp3' : 'assets/audio/computer_box.mp3',
    ));
  }

  // ✅ Winner Announce Pe Sound
  static void playWinnerSound() {
    _sfxPlayer.play(AssetSource('assets/audio/winner_sound.mp3'));
  }

  // ✅ Background Music Start Karo
  static void startBackgroundMusic() {
    _bgmPlayer.setReleaseMode(ReleaseMode.loop); // Loop pe rakho
    _bgmPlayer.play(AssetSource('assets/audio/background_music.mp3'));
  }

  // ✅ Background Music Stop Karo
  static void stopBackgroundMusic() {
    _bgmPlayer.stop();
  }

  // ✅ Game Close Hote Hi Audio Dispose Karo
  static void dispose() {
    _bgmPlayer.dispose();
    _sfxPlayer.dispose();
  }
}
