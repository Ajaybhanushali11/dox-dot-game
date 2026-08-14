const mongoose = require('mongoose');

const playerSchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
  username: { type: String, required: true },
  profileImage: { type: String, default: '' },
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
  dailyStreak: { type: Number, default: 0 },
  usernameSet: { type: Boolean, default: false },
});

module.exports = mongoose.model('Player', playerSchema);
