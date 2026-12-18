const express = require('express');
const router = express.Router();
const mongoose = require('mongoose');
const Player = require('../models/Player');
const jwt = require('jsonwebtoken');
const JWT_SECRET = process.env.JWT_SECRET;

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

// Authentication middleware
const authenticate = async (req, res, next) => {
  const authHeader = req.headers['authorization'];
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'Token required' });
  }
  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    req.userId = decoded.userId;
    next();
  } catch (err) {
    return res.status(401).json({ message: 'Invalid token' });
  }
};

// Helper to find a Player by either _id, userId, or username
async function findPlayer(id, username) {
  if (id) {
    if (mongoose.isValidObjectId(id)) {
      const p = await Player.findById(id);
      if (p) return p;
    }
    const p = await Player.findOne({ userId: id });
    if (p) return p;
  }
  if (username) {
    const p = await Player.findOne({ username });
    if (p) return p;
  }
  return null;
}

// Get friends list, incoming friend requests, and outgoing sent requests
router.get('/friends', authenticate, async (req, res) => {
  try {
    const player = await Player.findOne({ userId: req.userId })
      .populate('friends', 'username coins diamonds level wins losses profileImage userId _id')
      .populate('friendRequests', 'username coins diamonds level wins losses profileImage userId _id');
    
    if (!player) return res.status(404).json({ message: 'Player profile not found' });

    // Deduplicate friends by _id / userId
    const seenFriendIds = new Set();
    const uniqueFriends = [];
    for (const f of (player.friends || [])) {
      if (f && f._id) {
        const idKey = f._id.toString();
        if (!seenFriendIds.has(idKey)) {
          seenFriendIds.add(idKey);
          uniqueFriends.push(f);
        }
      }
    }

    // Deduplicate incoming friend requests
    const seenReqIds = new Set();
    const uniqueReqs = [];
    for (const r of (player.friendRequests || [])) {
      if (r && r._id) {
        const idKey = r._id.toString();
        const userIdKey = r.userId ? r.userId.toString() : '';
        if (idKey === player._id.toString() || userIdKey === req.userId.toString()) {
          continue;
        }
        if (!seenReqIds.has(idKey)) {
          seenReqIds.add(idKey);
          uniqueReqs.push(r);
        }
      }
    }

    // Find outgoing pending sent requests (Issue 1: sender's list shows pending state)
    const sentToPlayers = await Player.find({
      friendRequests: player._id
    }).select('username coins diamonds level wins losses profileImage userId _id');
    
    res.json({
      friends: uniqueFriends,
      friendRequests: uniqueReqs,
      sentRequests: sentToPlayers || [],
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get live player profile by userId or _id (Issue 2)
router.get('/live/:id', authenticate, async (req, res) => {
  try {
    const p = await findPlayer(req.params.id);
    if (!p) return res.status(404).json({ message: 'Player not found' });
    res.json(p);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Remove buddy (unfriend)
router.post('/friends/remove', authenticate, async (req, res) => {
  try {
    const { buddyId, buddyUsername } = req.body;
    const current = await Player.findOne({ userId: req.userId });
    if (!current) return res.status(404).json({ message: 'Current player profile not found' });

    const target = await findPlayer(buddyId, buddyUsername);
    if (!target) return res.status(404).json({ message: 'Target player not found' });

    const targetIdStr = target._id.toString();
    const targetUserIdStr = target.userId ? target.userId.toString() : '';
    const currentIdStr = current._id.toString();
    const currentUserIdStr = current.userId ? current.userId.toString() : req.userId.toString();

    // Remove friendship from both sides bidirectionally
    current.friends = (current.friends || []).filter(id => {
      const str = id.toString();
      return str !== targetIdStr && str !== targetUserIdStr;
    });
    target.friends = (target.friends || []).filter(id => {
      const str = id.toString();
      return str !== currentIdStr && str !== currentUserIdStr;
    });

    await current.save();
    await target.save();

    // Real-time socket notification to target user so their buddies list updates immediately
    const emitToUser = req.app.get('emitToUser');
    if (emitToUser) {
      const removePayload = {
        buddyId: currentUserIdStr,
        buddyPlayerId: currentIdStr,
        buddyUsername: current.username,
      };
      if (targetUserIdStr) emitToUser(targetUserIdStr, 'buddy_removed', removePayload);
      if (targetIdStr) emitToUser(targetIdStr, 'buddy_removed', removePayload);
      console.log(`📡 Emitted buddy_removed to ${targetUserIdStr} / ${targetIdStr}`);
    }

    res.json({ success: true, message: 'Buddy removed successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Mutual buddy addition (used when both players accept in-game)
router.post('/friends/add-mutual', authenticate, async (req, res) => {
  try {
    const { buddyId, buddyUsername } = req.body;
    const current = await Player.findOne({ userId: req.userId });
    if (!current) return res.status(404).json({ message: 'Current player profile not found' });

    const target = await findPlayer(buddyId, buddyUsername);
    if (!target) return res.status(404).json({ message: 'Target player not found' });

    if (current._id.toString() === target._id.toString()) {
      return res.status(400).json({ message: 'Cannot add yourself as a buddy' });
    }

    // Bidirectional friendship add
    if (!current.friends.some(id => id.toString() === target._id.toString())) {
      current.friends.push(target._id);
    }
    if (!target.friends.some(id => id.toString() === current._id.toString())) {
      target.friends.push(current._id);
    }

    // Remove any pending requests
    current.friendRequests = current.friendRequests.filter(id => id.toString() !== target._id.toString());
    target.friendRequests = target.friendRequests.filter(id => id.toString() !== current._id.toString());

    await current.save();
    await target.save();

    // Real-time socket notification
    const emitToUser = req.app.get('emitToUser');
    const targetUserIdStr = target.userId ? target.userId.toString() : '';
    const targetIdStr = target._id.toString();
    if (emitToUser) {
      const acceptedPayload = {
        friendId: current.userId ? current.userId.toString() : '',
        friendUsername: current.username,
        friend: {
          id: current.userId ? current.userId.toString() : current._id.toString(),
          userId: current.userId ? current.userId.toString() : '',
          _id: current._id.toString(),
          username: current.username,
          profileImage: current.profileImage || '',
          coins: current.coins ?? 5000,
          diamonds: current.diamonds ?? 25,
          wins: current.wins ?? 0,
          losses: current.losses ?? 0,
          level: current.level ?? 1,
        }
      };
      if (targetUserIdStr) emitToUser(targetUserIdStr, 'friend_request_accepted', acceptedPayload);
      if (targetIdStr) emitToUser(targetIdStr, 'friend_request_accepted', acceptedPayload);
    }

    res.json({ success: true, message: 'Mutual buddy added successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Send a friend request
router.post('/friend-request/send', authenticate, async (req, res) => {
  try {
    const { recipientId, recipientUsername } = req.body;
    
    const sender = await Player.findOne({ userId: req.userId });
    if (!sender) return res.status(404).json({ message: 'Sender profile not found' });
    
    const recipient = await findPlayer(recipientId, recipientUsername);
    if (!recipient) return res.status(404).json({ message: 'Recipient player not found' });
    
    if (sender._id.toString() === recipient._id.toString()) {
      return res.status(400).json({ message: 'Cannot add yourself as a buddy' });
    }
    
    if (sender.friends.some(id => id.toString() === recipient._id.toString())) {
      return res.status(400).json({ message: 'You are already friends' });
    }
    
    if (recipient.friendRequests.some(id => id.toString() === sender._id.toString())) {
      return res.status(400).json({ message: 'Friend request already sent' });
    }
    
    recipient.friendRequests.push(sender._id);
    await recipient.save();

    // Real-time notification to recipient presence sockets
    const emitToUser = req.app.get('emitToUser');
    const recipientUserIdStr = recipient.userId ? recipient.userId.toString() : '';
    const recipientIdStr = recipient._id.toString();
    if (emitToUser && (recipientUserIdStr || recipientIdStr)) {
      const payload = {
        senderId: sender.userId ? sender.userId.toString() : sender._id.toString(),
        senderUsername: sender.username,
        sender: {
          id: sender.userId ? sender.userId.toString() : sender._id.toString(),
          userId: sender.userId ? sender.userId.toString() : '',
          _id: sender._id.toString(),
          username: sender.username,
          profileImage: sender.profileImage || '',
          coins: sender.coins ?? 5000,
          diamonds: sender.diamonds ?? 25,
          wins: sender.wins ?? 0,
          losses: sender.losses ?? 0,
          level: sender.level ?? 1,
          xp: sender.xp ?? 0,
          averageScore: sender.averageScore ?? 0,
          totalScore: sender.totalScore ?? 0,
          gamesPlayed: sender.gamesPlayed ?? 0,
        }
      };
      if (recipientUserIdStr) emitToUser(recipientUserIdStr, 'friend_request_received', payload);
      if (recipientIdStr) emitToUser(recipientIdStr, 'friend_request_received', payload);
      console.log(`📡 Emitted friend_request_received via HTTP to ${recipientUserIdStr} / ${recipientIdStr}`);
    }
    
    res.json({ success: true, message: 'Friend request sent' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Accept a friend request
router.post('/friend-request/accept', authenticate, async (req, res) => {
  try {
    const { requesterId } = req.body;
    
    const receiver = await Player.findOne({ userId: req.userId });
    if (!receiver) return res.status(404).json({ message: 'Receiver profile not found' });
    
    const requester = await findPlayer(requesterId);
    if (!requester) return res.status(404).json({ message: 'Requester player not found' });
    
    receiver.friendRequests = receiver.friendRequests.filter(id => id.toString() !== requester._id.toString());
    
    if (!receiver.friends.some(id => id.toString() === requester._id.toString())) {
      receiver.friends.push(requester._id);
    }
    if (!requester.friends.some(id => id.toString() === receiver._id.toString())) {
      requester.friends.push(receiver._id);
    }
    
    await receiver.save();
    await requester.save();

    // Real-time notification to requester presence sockets so their buddies list updates immediately
    const emitToUser = req.app.get('emitToUser');
    const requesterUserIdStr = requester.userId ? requester.userId.toString() : '';
    const requesterIdStr = requester._id.toString();
    if (emitToUser && (requesterUserIdStr || requesterIdStr)) {
      const payload = {
        friendId: receiver.userId ? receiver.userId.toString() : receiver._id.toString(),
        friendUsername: receiver.username,
        friend: {
          id: receiver.userId ? receiver.userId.toString() : receiver._id.toString(),
          userId: receiver.userId ? receiver.userId.toString() : '',
          _id: receiver._id.toString(),
          username: receiver.username,
          profileImage: receiver.profileImage || '',
          coins: receiver.coins ?? 5000,
          diamonds: receiver.diamonds ?? 25,
          wins: receiver.wins ?? 0,
          losses: receiver.losses ?? 0,
          level: receiver.level ?? 1,
          xp: receiver.xp ?? 0,
          averageScore: receiver.averageScore ?? 0,
          totalScore: receiver.totalScore ?? 0,
          gamesPlayed: receiver.gamesPlayed ?? 0,
        }
      };
      if (requesterUserIdStr) emitToUser(requesterUserIdStr, 'friend_request_accepted', payload);
      if (requesterIdStr) emitToUser(requesterIdStr, 'friend_request_accepted', payload);
    }
    
    res.json({ success: true, message: 'Friend request accepted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Decline a friend request
router.post('/friend-request/decline', authenticate, async (req, res) => {
  try {
    const { requesterId } = req.body;
    
    const receiver = await Player.findOne({ userId: req.userId });
    if (!receiver) return res.status(404).json({ message: 'Receiver profile not found' });
    
    const requester = await findPlayer(requesterId);
    if (requester) {
      receiver.friendRequests = receiver.friendRequests.filter(id => id.toString() !== requester._id.toString());
    } else {
      receiver.friendRequests = receiver.friendRequests.filter(id => id.toString() !== requesterId.toString());
    }
    await receiver.save();

    const emitToUser = req.app.get('emitToUser');
    if (emitToUser) {
      if (requester?.userId) emitToUser(requester.userId.toString(), 'buddy_request_rejected', { fromPlayerId: req.userId });
      if (requester?._id) emitToUser(requester._id.toString(), 'buddy_request_rejected', { fromPlayerId: req.userId });
    }
    
    res.json({ success: true, message: 'Friend request declined' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Search players
router.get('/search', authenticate, async (req, res) => {
  try {
    const { username } = req.query;
    if (!username) return res.status(400).json({ message: 'Username query is required' });
    
    const currentPlayer = await Player.findOne({ userId: req.userId });
    
    const players = await Player.find({
      username: { $regex: username, $options: 'i' },
      _id: { $ne: currentPlayer ? currentPlayer._id : null }
    }).select('username coins diamonds level wins losses profileImage userId _id');
    
    res.json(players);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
