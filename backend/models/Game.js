const mongoose = require('mongoose');

const gameSchema = new mongoose.Schema({
  roomId: { type: String, required: true },
  players: [
    {
      playerId: { type: mongoose.Schema.Types.ObjectId, ref: 'Player' },
      socketId: String,
    }
  ],
  currentTurn: { type: Number, default: 0 }, // 0 for player 1, 1 for player 2
  moves: [Object], // Store move history
  winner: { type: mongoose.Schema.Types.ObjectId, ref: 'Player', default: null },
});

module.exports = mongoose.model('Game', gameSchema);
