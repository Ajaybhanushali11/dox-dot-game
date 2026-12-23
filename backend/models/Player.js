const mongoose = require('mongoose');

const playerSchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
  username: { type: String, required: true },
  profileImage: { type: String, default: '' },
  country: { type: String, default: '' },
  coins: { type: Number, default: 5000 },
  diamonds: { type: Number, default: 25 },
  wins: { type: Number, default: 0 },
  losses: { type: Number, default: 0 },
  averageScore: { type: Number, default: 0 },
  level: { type: Number, default: 1 },
  xp: { type: Number, default: 0 },
  totalScore: { type: Number, default: 0 },
  gamesPlayed: { type: Number, default: 0 },
  friends: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Player' }],
  friendRequests: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Player' }],
  lastClaimedAt: { type: Date, default: null },
  lastSpinAt: { type: Date, default: null },
  lastSpinId: { type: String, default: null },
  dailyStreak: { type: Number, default: 0 },
  winStreak: { type: Number, default: 0 },
  bestWinStreak: { type: Number, default: 0 },
  weeklyWins: { type: Number, default: 0 },
  weeklyResetAt: { type: Date, default: null },
  missionDate: { type: String, default: '' },
  missions: {
    matchesPlayed: { type: Number, default: 0 },
    boxesMade: { type: Number, default: 0 },
    matchesWon: { type: Number, default: 0 },
    claimed: {
      matchesPlayed: { type: Boolean, default: false },
      boxesMade: { type: Boolean, default: false },
      matchesWon: { type: Boolean, default: false },
    },
  },
  blockedPlayers: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Player' }],
  reports: [{
    reportedPlayerId: { type: mongoose.Schema.Types.ObjectId, ref: 'Player' },
    reason: { type: String, default: '' },
    createdAt: { type: Date, default: Date.now },
  }],
  allowFreeText: { type: Boolean, default: true },
  ownedCosmetics: [{ type: String }],
  usernameSet: { type: Boolean, default: false },
});

module.exports = mongoose.model('Player', playerSchema);
