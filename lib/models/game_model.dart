// lib/models/game_model.dart

class GameModel {
  final String title;
  final String prize;
  final String players;
  final String entryFee;
  final String color;

  GameModel({
    required this.title,
    required this.prize,
    required this.players,
    required this.entryFee,
    required this.color,
  });

  // Convert a map into a GameModel object
  factory GameModel.fromMap(Map<String, String> map) {
    return GameModel(
      title: map['title']!,
      prize: map['prize']!,
      players: map['players']!,
      entryFee: map['entryFee']!,
      color: map['color']!,
    );
  }
}
