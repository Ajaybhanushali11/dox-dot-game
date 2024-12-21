const mongoose = require('mongoose');

const GameSchema = new mongoose.Schema({
  grid: {
    type: Array, // 2D array representing the game grid
    required: true,
    default: Array(5).fill(Array(5).fill(null)), // Default 5x5 grid
  },
  players: [{
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Player',
  }],
  currentTurn: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Player',
    required: true,
  },
  winner: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Player',
    default: null,
  },
});

module.exports = mongoose.model('Game', GameSchema);
