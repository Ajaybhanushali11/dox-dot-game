const mongoose = require('mongoose');

const spinTransactionSchema = new mongoose.Schema({
  spinId: { type: String, required: true, unique: true, index: true },
  player: { type: mongoose.Schema.Types.ObjectId, ref: 'Player', required: true, index: true },
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
  prizeIndex: { type: Number, required: true },
  rewardCoins: { type: Number, required: true },
  status: { type: String, enum: ['pending', 'claimed'], default: 'pending' },
  createdAt: { type: Date, default: Date.now },
  claimedAt: { type: Date, default: null },
});

module.exports = mongoose.model('SpinTransaction', spinTransactionSchema);
