import '../audio/audio_manager.dart';

class AudioHelper {
  static void playLineTapSound(bool isPlayer1Turn) {
    AudioManager.playTapSoundFromTurn(isPlayer1Turn);
  }

  static void playBoxCompleteSound(bool isPlayer1Turn) {
    AudioManager.playBoxSoundFromTurn(isPlayer1Turn);
  }

  static void playWinSound() {
    AudioManager.playWinnerSound();
  }
}
