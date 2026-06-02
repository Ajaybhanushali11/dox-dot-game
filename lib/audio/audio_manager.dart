import 'package:audioplayers/audioplayers.dart';

class AudioManager {
  static final AudioPlayer _bgmPlayer = AudioPlayer();

  static bool isSoundEnabled = true;
  static bool isMusicEnabled = true;
 // static bool isBackgroundMusicPlaying = false; // Track music state
/*
  static Future<void> initialize() async {
    if (isMusicEnabled) {
    //  await startBackgroundMusic();
    }
  }*/

  static final AudioPlayer _tapPlayer = AudioPlayer();
  static AudioPlayer? _boxPlayer;

  // Plays tap sound based on the turn of the player
  static Future<void> playTapSoundFromTurn(bool isPlayer1Turn) async {
    if (!isSoundEnabled) return;

    final file = isPlayer1Turn ? 'player1_tap.mp3' : 'player2_tap.mp3';

    try {
      await _tapPlayer.stop();
      await _tapPlayer.setSource(AssetSource('audio/$file'));
      await _tapPlayer.play(AssetSource('audio/$file'));
    } catch (e) {
      print("Tap sound error: $e");
    }
  }

  // Plays the box completion sound based on the player's turn
  static Future<void> playBoxSoundFromTurn(bool isPlayer1Turn) async {
    if (!isSoundEnabled) return;

    final file = isPlayer1Turn ? 'player1_box.mp3' : 'player2_box.mp3';

    try {
      // Stop and release old instance if exists
      await _boxPlayer?.stop();
      await _boxPlayer?.release();
    } catch (e) {
      // ignore any errors safely
    }

    _boxPlayer = AudioPlayer();
    await _boxPlayer!.play(AssetSource('audio/$file'), volume: 1.0);
  }

  // Plays the winner sound when a player wins
  static Future<void> playWinnerSound() async {
    if (!isSoundEnabled) return;

    final tempPlayer = AudioPlayer();
    await tempPlayer.play(AssetSource('audio/winner.mp3'), volume: 1.0);
    tempPlayer.onPlayerComplete.listen((event) {
      tempPlayer.dispose();
    });
  }
/*
  // Starts background music
  static Future<void> startBackgroundMusic() async {
    if (!isMusicEnabled || isBackgroundMusicPlaying) return;

    await _bgmPlayer.setSource(AssetSource('audio/background_music.mp3'));
    _bgmPlayer.setReleaseMode(ReleaseMode.loop);
    await _bgmPlayer.resume();
    isBackgroundMusicPlaying = true;
  }

  // Stops background music
  static void stopBackgroundMusic() {
    _bgmPlayer.pause();
    isBackgroundMusicPlaying = false;
  }

  // Disposes of background music resources
  static void dispose() {
    _bgmPlayer.dispose();
  }

  // Pause background music during AI turn or specific mode
  static void pauseBackgroundMusic() {
    _bgmPlayer.pause();
    isBackgroundMusicPlaying = false;
  }

// Resume background music when returning to player turn
  static Future<void> resumeBackgroundMusic() async {
    if (!isMusicEnabled || isBackgroundMusicPlaying) return;
    await startBackgroundMusic();
  }*/
}
