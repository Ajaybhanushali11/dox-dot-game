class Player {
  final String id;
  final String username;
  final String profileImage;
  final int coins;
  final int diamonds;
  final int wins;
  final int losses;
  final double averageScore;
  final int level;
  final int xp;
  final int totalScore;
  final int gamesPlayed;

  Player({
    required this.id,
    required this.username,
    required this.coins,
    required this.diamonds,
    required this.wins,
    required this.losses,
    required this.averageScore,
    required this.level,
    required this.xp,
    required this.totalScore,
    required this.gamesPlayed,
    required this.profileImage,
  });
  // Factory constructor for development mode
  factory Player.development() {
    return Player(
      id: "dev_player_123",
      username: "Developer",
      profileImage: "assets/images/dev_avatar.png",
      coins: 10000,
      diamonds: 100,
      wins: 20,
      losses: 10,
      averageScore: 85.0,
      level: 5,
      xp: 2500,
      totalScore: 17000,
      gamesPlayed: 30,
    );
  }

  // Factory constructor for computer opponent
  factory Player.computer() {
    return Player(
      id: "computer_ai",
      username: "Computer",
      profileImage: "assets/images/computer_avatar.png",
      coins: 0,
      diamonds: 0,
      wins: 0,
      losses: 0,
      averageScore: 0,
      level: 1,
      xp: 0,
      totalScore: 0,
      gamesPlayed: 0,
    );
  }

  /*factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['_id'],
      username: json['username'],
      profileImage: json['profileImage'] ?? '', // ✅ parse it here too

      coins: json['coins'],
      diamonds: json['diamonds'],
      wins: json['wins'],
      losses: json['losses'],
      averageScore: (json['averageScore'] as num).toDouble(),
      level: json['level'],
      xp: json['xp'],
      totalScore: json['totalScore'],
      gamesPlayed: json['gamesPlayed'],
    );
  }*/
  /*//10/8
  factory Player.fromJson(Map<String, dynamic> json) {
  return Player(
    id: json['_id'] ?? '',
    username: json['username'] ?? 'Guest',
    profileImage: json['profileImage'] ?? 'assets/images/default_avatar.png',
    coins: json['coins'] ?? 0,
    diamonds: json['diamonds'] ?? 0,
    wins: json['wins'] ?? 0,
    losses: json['losses'] ?? 0,
    averageScore: (json['averageScore'] ?? 0).toDouble(),
    level: json['level'] ?? 1,
    xp: json['xp'] ?? 0,
    totalScore: json['totalScore'] ?? 0,
    gamesPlayed: json['gamesPlayed'] ?? 0,
  );
}
*/ // Player class (REPLACE the existing factory Player.fromJson block)

 factory Player.fromJson(Map<String, dynamic> json) {
    // 🛑 CRITICAL FIX: Ensure 'userId' is checked FIRST.
    // This forces the Player object to use the true linked User ID for matchmaking.
    final String playerId = 
        (json['userId'] as String?) ?? // 🎯 PRIORITY 1: Get the true linking ID
        (json['_id'] as String?) ??    // PRIORITY 2: Fallback to document ID
        (json['id'] as String?) ??     // PRIORITY 3: Fallback 
        'guest'; // Fallback

    // Safely extract the numeric value for averageScore
    final num averageScoreValue = json['averageScore'] as num? ?? 0;

    return Player(
        id: playerId, // ✅ FIXED: Now correctly stores the User ID

        username: json['username'] ?? 'Guest',
        profileImage: json['profileImage'] ?? 'assets/images/default_avatar.png',
        coins: json['coins'] ?? 0,
        diamonds: json['diamonds'] ?? 0,
        wins: json['wins'] ?? 0,
        losses: json['losses'] ?? 0,
        averageScore: averageScoreValue.toDouble(),
        level: json['level'] ?? 1,
        xp: json['xp'] ?? 0,
        totalScore: json['totalScore'] ?? 0,
        gamesPlayed: json['gamesPlayed'] ?? 0,
    );
}
  Map<String, dynamic> toJson() {
    return {
      // 🛑 FIX: Send the stored ID (which is the true User ID) as 'userId' to align with the server schema.
      'userId':
          id, // Send the true User ID back to the server in the correct field.
      '_id': id,
      'username': username,
      'profileImage': profileImage,
      'coins': coins,
      'diamonds': diamonds,
      'wins': wins,
      'losses': losses,
      'averageScore': averageScore,
      'level': level,
      'xp': xp,
      'totalScore': totalScore,
      'gamesPlayed': gamesPlayed,
    };
  }

  // Copy with method for immutability
  Player copyWith({
    String? id,
    String? username,
    String? profileImage,
    int? coins,
    int? diamonds,
    int? wins,
    int? losses,
    double? averageScore,
    int? level,
    int? xp,
    int? totalScore,
    int? gamesPlayed,
  }) {
    return Player(
      id: id ?? this.id,
      username: username ?? this.username,
      profileImage: profileImage ?? this.profileImage,
      coins: coins ?? this.coins,
      diamonds: diamonds ?? this.diamonds,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      averageScore: averageScore ?? this.averageScore,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      totalScore: totalScore ?? this.totalScore,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
    );
  }
}
