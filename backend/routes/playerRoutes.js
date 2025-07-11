const express = require('express');
const router = express.Router();
const Player = require('../models/Player');

router.get('/', (req, res) => {
  res.json({ message: 'This is the games player troute' });
});


// Create a new player
router.post('/player', async (req, res) => {
  try {
    const { username } = req.body;
    const newPlayer = new Player({ username });
    await newPlayer.save();
    res.status(201).json(newPlayer);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get player details
router.get('/player/:id', async (req, res) => {
  try {
    const player = await Player.findById(req.params.id);
    if (!player) return res.status(404).json({ message: 'Player not found' });
    res.json(player);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
