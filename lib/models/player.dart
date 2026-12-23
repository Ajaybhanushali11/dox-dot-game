class Player {
  final String id;
  final String username;
  final String profileImage;
  final String country;
  final int coins;
  final int diamonds;
  final int wins;
  final int losses;
  final double averageScore;
  final int level;
  final int xp;
  final int totalScore;
  final int gamesPlayed;
  final bool usernameSet;
  final int winStreak;
  final int bestWinStreak;
  final int weeklyWins;

  Player({
    required this.id,
    required this.username,
    required this.coins,
    this.country = '',
    required this.diamonds,
    required this.wins,
    required this.losses,
    required this.averageScore,
    required this.level,
    required this.xp,
    required this.totalScore,
    required this.gamesPlayed,
    required this.profileImage,
    required this.usernameSet,
    this.winStreak = 0,
    this.bestWinStreak = 0,
    this.weeklyWins = 0,
  });
  // Factory constructor for development mode
  factory Player.development() {
    return Player(
      id: "dev_player_123",
      username: "Developer",
      profileImage: "assets/images/dev_avatar.png",
      country: 'India',
      coins: 10000,
      diamonds: 100,
      wins: 20,
      losses: 10,
      averageScore: 85.0,
      level: 5,
      xp: 2500,
      totalScore: 17000,
      gamesPlayed: 30,
      usernameSet: true,
    );
  }

  // Factory constructor for computer opponent
  factory Player.computer() {
    return Player(
      id: "computer_ai",
      username: "Computer",
      profileImage: "assets/images/computer_avatar.png",
      country: '',
      coins: 0,
      diamonds: 0,
      wins: 0,
      losses: 0,
      averageScore: 0,
      level: 1,
      xp: 0,
      totalScore: 0,
      gamesPlayed: 0,
      usernameSet: true,
    );
  }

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
        country: json['country'] ?? '',
        coins: json['coins'] ?? 0,
        diamonds: json['diamonds'] ?? 0,
        wins: json['wins'] ?? 0,
        losses: json['losses'] ?? 0,
        averageScore: averageScoreValue.toDouble(),
        level: json['level'] ?? 1,
        xp: json['xp'] ?? 0,
        totalScore: json['totalScore'] ?? 0,
        gamesPlayed: json['gamesPlayed'] ?? 0,
        usernameSet: json['usernameSet'] ?? false,
        winStreak: json['winStreak'] ?? 0,
        bestWinStreak: json['bestWinStreak'] ?? 0,
        weeklyWins: json['weeklyWins'] ?? 0,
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
      'country': country,
      'coins': coins,
      'diamonds': diamonds,
      'wins': wins,
      'losses': losses,
      'averageScore': averageScore,
      'level': level,
      'xp': xp,
      'totalScore': totalScore,
      'gamesPlayed': gamesPlayed,
      'usernameSet': usernameSet,
      'winStreak': winStreak,
      'bestWinStreak': bestWinStreak,
      'weeklyWins': weeklyWins,
    };
  }

  // Copy with method for immutability
  Player copyWith({
    String? id,
    String? username,
    String? profileImage,
    String? country,
    int? coins,
    int? diamonds,
    int? wins,
    int? losses,
    double? averageScore,
    int? level,
    int? xp,
    int? totalScore,
    int? gamesPlayed,
    bool? usernameSet,
    int? winStreak,
    int? bestWinStreak,
    int? weeklyWins,
  }) {
    return Player(
      id: id ?? this.id,
      username: username ?? this.username,
      profileImage: profileImage ?? this.profileImage,
      country: country ?? this.country,
      coins: coins ?? this.coins,
      diamonds: diamonds ?? this.diamonds,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      averageScore: averageScore ?? this.averageScore,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      totalScore: totalScore ?? this.totalScore,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      usernameSet: usernameSet ?? this.usernameSet,
      winStreak: winStreak ?? this.winStreak,
      bestWinStreak: bestWinStreak ?? this.bestWinStreak,
      weeklyWins: weeklyWins ?? this.weeklyWins,
    );
  }
}
