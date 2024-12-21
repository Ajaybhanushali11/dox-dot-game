const express = require('express');
const router = express.Router();
const Game = require('../models/game');

// Handle GET requests to /api/games
router.get('/', (req, res) => {
  res.json({ message: 'Game data endpoint'  });
});


// Create a new game
router.post('/game', async (req, res) => {
  try {
    const { player1, player2 } = req.body;
    const newGame = new Game({
      players: [player1, player2],
      currentTurn: player1,
    });
    await newGame.save();
    res.status(201).json(newGame);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get game details
router.get('/game/:id', async (req, res) => {
  try {
    const game = await Game.findById(req.params.id).populate('players');
    if (!game) return res.status(404).json({ message: 'Game not found' });
    res.json(game);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
