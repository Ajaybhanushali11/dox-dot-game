const path = require("path");
const dotenv = require("dotenv");

// Project-root .env is the shared source for server/frontend URLs.
dotenv.config({ path: path.join(__dirname, "../.env") });
// Backend-only values load from backend/.env without overriding shared URLs.
dotenv.config({ path: path.join(__dirname, ".env") });

const express = require("express");
const mongoose = require("mongoose");
const bcrypt = require("bcrypt");
const jwt = require("jsonwebtoken");
const http = require("http");
const { Server } = require("socket.io");
const bodyParser = require("body-parser");
const cors = require("cors");
//const { OAuth2Client } = require('google-auth-library');

const gameRoutes = require("./routes/gameRoutes");
const playerRoutes = require("./routes/playerRoutes");
const User = require("./models/user");
const Game = require("./models/Game");
const Player = require("./models/Player");
const SpinTransaction = require("./models/SpinTransaction");

const app = express();
const server = http.createServer(app);

const SERVER_IP = (process.env.SERVER_IP || "0.0.0.0").trim();
const PORT = (process.env.SERVER_PORT || "3000").trim();
const FRONTEND_IP = (process.env.FRONTEND_IP || process.env.SERVER_IP || "localhost").trim();
const FRONTEND_PORT = (process.env.FRONTEND_PORT || process.env.SERVER_PORT || "3000").trim();

const frontendOrigin = `http://${FRONTEND_IP}:${FRONTEND_PORT}`;
const serverOrigin = `http://${SERVER_IP}:${PORT}`;

const allowedOrigins = Array.from(new Set([
  frontendOrigin,
  serverOrigin,
]));

// Add wildcard localhost and LAN IPs for development
if (process.env.NODE_ENV !== "production") {
  allowedOrigins.push(/^http:\/\/localhost:\d+$/);
  allowedOrigins.push(/^http:\/\/127\.0\.0\.1:\d+$/);
  allowedOrigins.push(/^http:\/\/192\.168\.\d+\.\d+(:\d+)?$/);
  allowedOrigins.push(/^http:\/\/10\.0\.2\.2(:\d+)?$/);
};

const dynamicOrigin = function (origin, callback) {
  if (!origin) return callback(null, true); // allow non-browser requests (Flutter mobile, Postman, curl)
  
  const isAllowed = allowedOrigins.some((allowed) =>
    allowed instanceof RegExp ? allowed.test(origin) : allowed === origin
  );
  
  if (isAllowed || process.env.NODE_ENV !== "production") {
    callback(null, true);
  } else {
    callback(new Error("Not allowed by CORS"));
  }
};

const corsOptions = {
  origin: process.env.NODE_ENV === "production" ? dynamicOrigin : true,
  credentials: true,
};

app.use(express.json());
app.use(bodyParser.json());
app.use(cors(corsOptions));

const io = new Server(server, {
  pingTimeout: 60000,
  pingInterval: 25000,
  cors: {
    origin: "*",
    methods: ["GET", "POST"],
    credentials: true,
  },
});

let rooms = {};
const waiting = [];

// ── Type B (Reset Style) XP & Leveling System ──────────────────────────────
const baseXP = 90;
const xpIncreasePerLevel = 10;
const LEVEL_UP_REWARD = 2000;

function getXPTarget(level) {
  return baseXP + (Math.max(1, level || 1) - 1) * xpIncreasePerLevel;
}

// Carry Reset: XP resets toward 0 each level, excess XP carries forward
function addXP(currentXP, currentLevel, earnedXP) {
  let xp = (currentXP || 0) + earnedXP;
  let level = currentLevel || 1;
  let target = getXPTarget(level);

  while (xp >= target) {
    xp -= target;
    level++;
    target = getXPTarget(level);
  }

  return {
    level: level,
    currentXP: xp,
    targetXP: target,
  };
}

// Call this after every match: Win -> +30 XP, Loss -> 0 XP
function applyMatchXP(currentXP, currentLevel, isWinner) {
  const earnedXP = isWinner ? 30 : 0;
  return addXP(currentXP, currentLevel, earnedXP);
}

function getWeekStartKey() {
  const now = new Date();
  const day = now.getDay();
  const mondayOffset = day === 0 ? -6 : 1 - day;
  const monday = new Date(now);
  monday.setDate(now.getDate() + mondayOffset);
  monday.setHours(0, 0, 0, 0);
  return monday.toISOString().slice(0, 10);
}

async function ensureWeeklyReset(weekKey) {
  const players = await Player.find({ weeklyResetAt: { $ne: new Date(`${weekKey}T00:00:00Z`) } });
  if (players.length === 0) return;
  const candidates = await Player.find({ weeklyWins: { $gt: 0 } })
    .sort({ weeklyWins: -1, wins: -1 })
    .limit(3);
  const rewards = [500, 300, 150];
  for (let i = 0; i < candidates.length; i++) {
    candidates[i].coins = (candidates[i].coins || 0) + rewards[i];
    await candidates[i].save();
  }
  await Player.updateMany({}, {
    $set: { weeklyWins: 0, weeklyResetAt: new Date(`${weekKey}T00:00:00Z`) },
  });
}

function normalizePlayerXP(player) {
  if (!player) return;
  if (!player.level || player.level < 1) player.level = 1;
  const target = getXPTarget(player.level);
  // Migration: Existing accounts with old raw/incompatible XP reset to 0 at current level
  if (player.xp === undefined || player.xp === null || player.xp < 0 || player.xp >= target) {
    player.xp = 0;
  }
}

async function findPlayerDoc(identifier) {
  if (!identifier || identifier === 'draw' || identifier === 'guest') return null;
  const idStr = identifier.toString().trim();

  try {
    // 1. Try finding by userId as ObjectId or String
    if (mongoose.isValidObjectId(idStr)) {
      let p = await Player.findOne({ userId: new mongoose.Types.ObjectId(idStr) });
      if (p) return p;
      p = await Player.findById(idStr);
      if (p) return p;
    }
    let p = await Player.findOne({ userId: idStr });
    if (p) return p;

    // 2. Try finding by username
    p = await Player.findOne({ username: idStr });
    if (p) return p;
  } catch (err) {
    console.error('Error in findPlayerDoc:', err);
  }
  return null;
}

// ── Online Presence ──────────────────────────────────────────────────────────
// Maps userId / playerId string → Set of active socketId strings
const connectedUsers = new Map();

function registerConnectedUser(id, socketId) {
  if (!id) return;
  const key = id.toString();
  if (!connectedUsers.has(key)) {
    connectedUsers.set(key, new Set());
  }
  connectedUsers.get(key).add(socketId);
}

function removeConnectedUser(id, socketId) {
  if (!id) return;
  const key = id.toString();
  if (connectedUsers.has(key)) {
    const set = connectedUsers.get(key);
    set.delete(socketId);
    if (set.size === 0) {
      connectedUsers.delete(key);
    }
  }
}

function isUserConnected(id) {
  if (!id) return false;
  const set = connectedUsers.get(id.toString());
  return !!(set && set.size > 0);
}

function emitToUser(id, eventName, data) {
  if (!id) return;
  const set = connectedUsers.get(id.toString());
  if (set && set.size > 0) {
    for (const socketId of set) {
      io.to(socketId).emit(eventName, data);
    }
  }
}

app.set('io', io);
app.set('connectedUsers', connectedUsers);
app.set('registerConnectedUser', registerConnectedUser);
app.set('removeConnectedUser', removeConnectedUser);
app.set('isUserConnected', isUserConnected);
app.set('emitToUser', emitToUser);

// Improved room management
// Improved room management (Updated to handle two players)
function createRoom(roomId, player1Id, player2Id) {
  rooms[roomId] = {
    players: [player1Id, player2Id],
    currentPlayer: player1Id, // player1 starts the game
    lines: [],
    scores: { [player1Id]: 0, [player2Id]: 0 },
    completedBoxes: [], // Added for box tracking
    createdAt: Date.now(),
  };
} /*
// Add this at the top of your server.js
function isValidMove(roomId, move) {
  // Basic validation - expand as needed
  return !!roomId && !!move && !!move.from && !!move.to && !!move.playerId;
}
*/
function isValidMove(roomId, move) {
  if (!roomId || !move || !move.from || !move.to || !move.playerId) {
    return false;
  }
  return true;
}
//const client = new OAuth2Client(process.env.GOOGLE_CLIENT_ID);

mongoose
  .connect(process.env.MONGO_URL || "mongodb://localhost:27017/box_dot_game")
  .then(() => console.log("MongoDB connected!"))
  .catch((err) => console.error("MongoDB connection error:", err));

const JWT_SECRET = process.env.JWT_SECRET;
console.log("JWT_SECRET:", JWT_SECRET);

app.post("/verifyToken", (req, res) => {
  const authHeader = req.headers["authorization"];

  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    console.log("Token missing in request");
    return res.status(401).json({ valid: false, message: "Token required" });
  }
  const token = authHeader.split(" ")[1];

  jwt.verify(token, JWT_SECRET, (err, decoded) => {
    if (err) {
      console.log("Token verification failed:", err.message);
      return res.status(401).json({ valid: false, message: "Invalid token" });
    }
    // Yaha decode karke payload dekho
    const decodedToken = jwt.decode(token);
    console.log("Decoded Token:", decodedToken);

    console.log("Token verified successfully:", decoded);
    res
      .status(200)
      .json({ valid: true, message: "Token valid", userId: decoded.userId });
  });
});

app.post("/login", async (req, res) => {
  console.log("Login API hit");
  const { email, username, password } = req.body;
  const loginIdentifier = username || email;

  try {
    let user = await User.findOne({ email: loginIdentifier });
    if (!user) {
      // Try to find by username in Player collection
      const playerLookup = await Player.findOne({ username: loginIdentifier });
      if (playerLookup) {
        user = await User.findById(playerLookup.userId);
      }
    }

    if (!user) {
      console.log("User not found for identifier:", loginIdentifier);
      return res.status(401).json({ message: "Invalid username/email or password" });
    }

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      console.log("Invalid password for email:", user.email);
      return res.status(401).json({ message: "Invalid email or password" });
    }

    let player = await Player.findOne({ userId: user._id });
    if (!player) {
      const base = (user.email || "user").split("@")[0].replace(/[^a-zA-Z0-9_]/g, "") || "user";
      const safeBase = base.length < 3 ? base.padEnd(3, "_") : base;
      let finalUsername = safeBase;
      let suffixCounter = 2;
      while (await Player.findOne({ username: finalUsername })) {
        finalUsername = `${safeBase}_${suffixCounter++}`;
      }
      player = await new Player({
        userId: user._id,
        username: finalUsername,
        wins: 0,
        losses: 0,
        averageScore: 0,
        coins: 5000,
        diamonds: 10,
        level: 1,
        xp: 0,
        totalScore: 0,
        gamesPlayed: 0,
        usernameSet: true,
      }).save();
    }

    const token = jwt.sign({ userId: user._id }, JWT_SECRET, {
      expiresIn: "1d",
    });

    console.log("Generated Token:", token);
    res.status(200).json({
      message: "Login successful",
      token: token,
      player: player,
    });
  } catch (error) {
    console.error("Login error:", error);
    res.status(500).json({ message: "Server error", error: error.message });
  }
});
/*
// 🔹 Google Sign-In API
app.post('/google-login', async (req, res) => {
  const { token } = req.body;
  console.log("Received Google Token:", token); // Log received token

  try {
    const ticket = await client.verifyIdToken({
      idToken: token,
      audience: process.env.GOOGLE_CLIENT_ID, // ✅ Fix: Removed extra quotes
    });

    const { email, name, picture } = ticket.getPayload(); // Extract user info

    let user = await User.findOne({ email });
    if (!user) {
      user = await User.create({ 
        email, 
        name, // ✅ Store name 
        picture, // ✅ Store profile picture
        authProvider: "google" // ✅ Optional: To identify Google users
      });
    }

    const jwtToken = jwt.sign({ userId: user._id },
       process.env.JWT_SECRET,
        { expiresIn: '7d' ,});

    es.status(200).json({ success: true,      message: "Google Sign-In Successful",
      token: jwtToken, user });
  } catch (error) {
    console.error("Google Sign-In Error:", error); // ✅ Log error for debugging
    res.status(400).json({ success: false, message: "Invalid Google Token" });
  }
})
*/
/*
app.post('/login', async (req, res) => {
  console.log("Login API hit");
  const { email, password } = req.body;
  try {
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      console.log("Invalid password for email:", email);

      return res.status(401).json({ message: 'Invalid email or password' });
    }
    // Create JWT token

    const token = jwt.sign({ userId: user._id }, JWT_SECRET, { expiresIn: '1d' });
    console.log("Generated Token:", token);
    res.status(200).json({ message: 'Login successful', token: token });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});
*/
app.post("/register", async (req, res) => {
  console.log("=== Register API hit ===");
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({ message: "Email and password are required" });
  }

  try {
    const existingUser = await User.findOne({ email });
    if (existingUser) {
      console.log("User already registered:", email);
      return res.status(409).json({ message: "Email already registered" });
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const newUser = new User({
      email,
      password: hashedPassword,
    });

    await newUser.save();

    // Auto-generate username from email
    const emailPrefix = email.split("@")[0];
    let sanitizedBase = emailPrefix.replace(/[^a-zA-Z0-9_]/g, "");
    if (sanitizedBase.length === 0) {
      sanitizedBase = "user";
    } else if (sanitizedBase.length < 3) {
      sanitizedBase = sanitizedBase.padEnd(3, "_");
    }

    let finalUsername = sanitizedBase;
    let isUnique = false;
    let suffixCounter = 2;

    while (!isUnique) {
      const collision = await Player.findOne({ username: finalUsername });
      if (!collision) {
        isUnique = true;
      } else {
        finalUsername = `${sanitizedBase}_${suffixCounter}`;
        suffixCounter++;
      }
    }

    // ✅ Create Player stats along with User
    const newPlayer = new Player({
      userId: newUser._id, // Link player with user
      username: finalUsername,
      wins: 0,
      losses: 0,
      averageScore: 0,
      coins: 5000,
      diamonds: 10,
      level: 1,
      xp: 0,
      totalScore: 0,
      gamesPlayed: 0,
      usernameSet: true,
    });
    await newPlayer.save();

    console.log("New user registered:", newUser);
    console.log("New player created:", newPlayer);

    const token = jwt.sign({ userId: newUser._id }, JWT_SECRET, {
      expiresIn: "1d",
    });

    res.status(201).json({
      success: true,
      message: "User registered successfully",
      token: token,
      player: newPlayer,
    });
  } catch (error) {
    console.error("Registration error:", error);

    //  MongoDB duplicate key error
    if (error.code === 11000) {
      return res.status(409).json({ message: "Email already registered" });
    }
    res.status(500).json({ message: "Server error", error: error.message });
  }
});

app.post("/update-username", async (req, res) => {
  const authHeader = req.headers["authorization"];
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return res.status(401).json({ message: "Token required" });
  }
  const token = authHeader.split(" ")[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const userId = decoded.userId;
    const { username, country, profileImage } = req.body;

    if (!username || username.length < 3 || !/^[a-zA-Z0-9_]+$/.test(username)) {
      return res.status(400).json({ message: "Min 3 characters, alphanumeric & underscore only." });
    }

    const existingPlayer = await Player.findOne({ username });
    if (existingPlayer && existingPlayer.userId.toString() !== userId.toString()) {
      return res.status(409).json({ message: "Username already taken." });
    }

    const player = await Player.findOne({ userId });
    if (!player) {
      return res.status(404).json({ message: "Player profile not found." });
    }

    player.username = username;
    if (typeof country === "string") player.country = country.trim();
    if (typeof profileImage === "string") player.profileImage = profileImage;
    player.usernameSet = true;
    await player.save();

    res.status(200).json({ success: true, player });
  } catch (err) {
    console.error("Update username error:", err);
    res.status(500).json({ message: "Server error", error: err.message });
  }
});

//new code add 10/8
// server.js (ADDITION: Game Logic Functions)
// server.js (Core Game Logic Functions)
const GRID_SIZE = 5; // Must match Dart's gridSize
const SPACING = 100; // Must match Dart's spacing (Essential for synchronization)
const TOLERANCE = 5;
const TURN_DURATION_MS = 15000;
const DISCONNECT_GRACE_MS = 60000;
const MAX_TIMEOUTS = 5;
// For safe float comparison

// Helper: Safely check if a line exists (essential for float accuracy)
function isLineDrawn(roomLines, p1, p2) {
  return roomLines.some((line) => {
    const coordsEqual = (c1, c2) => Math.abs(c1 - c2) < TOLERANCE; // Check p1-p2 (Forward)

    const matchForward =
      coordsEqual(line.from.x, p1.x) &&
      coordsEqual(line.from.y, p1.y) &&
      coordsEqual(line.to.x, p2.x) &&
      coordsEqual(line.to.y, p2.y); // Check p2-p1 (Reverse)

    const matchReverse =
      coordsEqual(line.from.x, p2.x) &&
      coordsEqual(line.from.y, p2.y) &&
      coordsEqual(line.to.x, p1.x) &&
      coordsEqual(line.to.y, p1.y);

    return matchForward || matchReverse;
  });
}

function getRoomGridSize(room) {
  const gridSize = Number(room?.gridSize);
  return [4, 5, 6].includes(gridSize) ? gridSize : GRID_SIZE;
}

function normalizeGridPoint(point) {
  return {
    x: Math.round(Number(point.x) / SPACING) * SPACING,
    y: Math.round(Number(point.y) / SPACING) * SPACING,
  };
}

function isValidGridLine(room, move) {
  if (!move?.from || !move?.to) return false;
  const from = normalizeGridPoint(move.from);
  const to = normalizeGridPoint(move.to);
  const gridSize = getRoomGridSize(room);
  const maxCoord = (gridSize - 1) * SPACING;
  const withinGrid =
    from.x >= 0 && from.y >= 0 && to.x >= 0 && to.y >= 0 &&
    from.x <= maxCoord && from.y <= maxCoord &&
    to.x <= maxCoord && to.y <= maxCoord;
  const distance = Math.abs(from.x - to.x) + Math.abs(from.y - to.y);
  return withinGrid && distance === SPACING;
}

function getValidMoves(room) {
  const gridSize = getRoomGridSize(room);
  const validMoves = [];
  for (let row = 0; row < gridSize; row++) {
    for (let col = 0; col < gridSize; col++) {
      const from = { x: col * SPACING, y: row * SPACING };
      if (col + 1 < gridSize) {
        validMoves.push({ from, to: { x: (col + 1) * SPACING, y: row * SPACING } });
      }
      if (row + 1 < gridSize) {
        validMoves.push({ from, to: { x: col * SPACING, y: (row + 1) * SPACING } });
      }
    }
  }
  return validMoves.filter((candidate) =>
    !isLineDrawn(room.lines || [], candidate.from, candidate.to)
  );
}

function scheduleTurnTimer(roomId) {
  const room = rooms[roomId];
  if (!room || room.isFinished || !room.currentPlayer) return;
  if (room.turnTimer) clearTimeout(room.turnTimer);
  room.turnEndsAt = Date.now() + TURN_DURATION_MS;
  room.turnTimer = setTimeout(() => {
    handleTurnTimeout(roomId, room.currentPlayer);
  }, TURN_DURATION_MS);
  io.to(roomId).emit("turn_update", {
    currentPlayer: room.currentPlayer,
    turnEndsAt: room.turnEndsAt,
  });
}

async function endMatch(roomId, winnerId, loserId, winnerScore = 0, loserScore = 0) {
  const room = rooms[roomId];
  if (room?.outcomeProcessed) return;
  if (room) room.outcomeProcessed = true;
  if (room) room.isFinished = true;
  if (room?.turnTimer) clearTimeout(room.turnTimer);
  const entryFee = (room && room.entryFee) ? Number(room.entryFee) : 100;
  const prizeCoins = Math.floor(entryFee * 1.9); // 100 fee -> +190 coins win payout

  console.log(`🏆 Processing match outcome for Room ${roomId}: Winner=${winnerId}, Loser=${loserId}, Fee=${entryFee}, Prize=${prizeCoins}`);

  let winnerData = null;
  let loserData = null;

  try {
    const todayKey = new Date().toISOString().slice(0, 10);
    const currentWeek = getWeekStartKey();
    await ensureWeeklyReset(currentWeek);

    if (winnerId && winnerId !== 'draw') {
      const winner = await findPlayerDoc(winnerId);
      if (winner) {
        normalizePlayerXP(winner);
        if (winner.missionDate !== todayKey) {
          winner.missionDate = todayKey;
          winner.missions = {
            matchesPlayed: 0,
            boxesMade: 0,
            matchesWon: 0,
            claimed: { matchesPlayed: false, boxesMade: false, matchesWon: false },
          };
        }
        winner.missions ||= {};
        winner.missions.claimed ||= {};
        winner.wins = (winner.wins || 0) + 1;
        winner.winStreak = (winner.winStreak || 0) + 1;
        winner.bestWinStreak = Math.max(winner.bestWinStreak || 0, winner.winStreak);
        winner.weeklyWins = (winner.weeklyWins || 0) + 1;
        const streakBonus = winner.winStreak === 3 ? 50 : winner.winStreak === 5 ? 100 : 0;
        winner.coins = (winner.coins || 0) + prizeCoins + streakBonus;
        winner.gamesPlayed = (winner.gamesPlayed || 0) + 1;
        winner.totalScore = (winner.totalScore || 0) + (Number(winnerScore) || 0);
        winner.missions.matchesPlayed = (winner.missions.matchesPlayed || 0) + 1;
        winner.missions.matchesWon = (winner.missions.matchesWon || 0) + 1;
        winner.missions.boxesMade = (winner.missions.boxesMade || 0) + (Number(winnerScore) || 0);

        const totalWinnerGames = (winner.wins || 0) + (winner.losses || 0);
        winner.averageScore = totalWinnerGames > 0
            ? winner.wins / totalWinnerGames
            : 0;

        const previousLevel = winner.level || 1;
        const xpResult = applyMatchXP(winner.xp, winner.level, true);
        winner.level = xpResult.level;
        winner.xp = xpResult.currentXP;
        const levelUpReward =
          xpResult.level > previousLevel ? LEVEL_UP_REWARD : 0;
        if (levelUpReward > 0) {
          winner.coins = (winner.coins || 0) + levelUpReward;
        }

        await winner.save();
        winnerData = {
          id: winner.userId ? winner.userId.toString() : winner._id.toString(),
          userId: winner.userId ? winner.userId.toString() : winner._id.toString(),
          _id: winner._id.toString(),
          username: winner.username,
          coins: winner.coins,
          wins: winner.wins,
          losses: winner.losses,
          level: winner.level,
          xp: winner.xp,
          targetXP: xpResult.targetXP,
          averageScore: winner.averageScore,
          gamesPlayed: winner.gamesPlayed,
          totalScore: winner.totalScore,
          winStreak: winner.winStreak,
          bestWinStreak: winner.bestWinStreak,
          streakBonus,
          weeklyWins: winner.weeklyWins,
          missions: winner.missions,
          levelUpReward,
        };
        console.log(`✅ [Winner Saved] ${winner.username} -> Coins: ${winner.coins} (+${prizeCoins}), Wins: ${winner.wins}, Losses: ${winner.losses}, Level: ${winner.level}, XP: ${winner.xp}/${xpResult.targetXP}, Avg: ${winner.averageScore.toFixed(1)}%`);
      } else {
        console.error(`❌ [Winner Not Found] Could not find player doc for winnerId: ${winnerId}`);
      }
    }

    if (loserId && loserId !== 'draw') {
      const loser = await findPlayerDoc(loserId);
      if (loser) {
        normalizePlayerXP(loser);
        if (loser.missionDate !== todayKey) {
          loser.missionDate = todayKey;
          loser.missions = {
            matchesPlayed: 0,
            boxesMade: 0,
            matchesWon: 0,
            claimed: { matchesPlayed: false, boxesMade: false, matchesWon: false },
          };
        }
        loser.missions ||= {};
        loser.missions.claimed ||= {};
        loser.losses = (loser.losses || 0) + 1;
        loser.winStreak = 0;
        loser.coins = Math.max(0, (loser.coins || 0) - entryFee);
        loser.gamesPlayed = (loser.gamesPlayed || 0) + 1;
        loser.totalScore = (loser.totalScore || 0) + (Number(loserScore) || 0);
        loser.missions.matchesPlayed = (loser.missions.matchesPlayed || 0) + 1;
        loser.missions.boxesMade = (loser.missions.boxesMade || 0) + (Number(loserScore) || 0);

        const totalLoserGames = (loser.wins || 0) + (loser.losses || 0);
        loser.averageScore = totalLoserGames > 0
            ? loser.wins / totalLoserGames
            : 0;

        const xpResult = applyMatchXP(loser.xp, loser.level, false);
        loser.level = xpResult.level;
        loser.xp = xpResult.currentXP;

        await loser.save();
        loserData = {
          id: loser.userId ? loser.userId.toString() : loser._id.toString(),
          userId: loser.userId ? loser.userId.toString() : loser._id.toString(),
          _id: loser._id.toString(),
          username: loser.username,
          coins: loser.coins,
          wins: loser.wins,
          losses: loser.losses,
          level: loser.level,
          xp: loser.xp,
          targetXP: xpResult.targetXP,
          averageScore: loser.averageScore,
          gamesPlayed: loser.gamesPlayed,
          totalScore: loser.totalScore,
          winStreak: loser.winStreak,
          weeklyWins: loser.weeklyWins,
          missions: loser.missions,
        };
        console.log(`✅ [Loser Saved] ${loser.username} -> Coins: ${loser.coins} (-${entryFee}), Wins: ${loser.wins}, Losses: ${loser.losses}, Level: ${loser.level}, XP: ${loser.xp}/${xpResult.targetXP}, Avg: ${loser.averageScore.toFixed(1)}%`);
      } else {
        console.error(`❌ [Loser Not Found] Could not find player doc for loserId: ${loserId}`);
      }
    }

    const outcomePayload = {
      roomId,
      winnerId,
      loserId,
      entryFee,
      prizeCoins,
      winnerData,
      loserData,
      levelUpReward: winnerData?.levelUpReward || 0,
    };

    io.to(roomId).emit("match_result", outcomePayload);
    io.to(roomId).emit("game_stats_updated", { success: true });

    if (winnerId && winnerId !== 'draw') emitToUser(winnerId, "match_result", outcomePayload);
    if (loserId && loserId !== 'draw') emitToUser(loserId, "match_result", outcomePayload);
  } catch (error) {
    console.error("Error in endMatch:", error);
  }
}

async function handleTurnTimeout(roomId, playerId) {
  const room = rooms[roomId];
  if (!room || room.isFinished || room.currentPlayer !== playerId) return;
  if (room.turnTimer) {
    clearTimeout(room.turnTimer);
    room.turnTimer = null;
  }

  room.timeoutCounts ||= {};
  room.timeoutCounts[playerId] = (room.timeoutCounts[playerId] || 0) + 1;
  const timeoutCount = room.timeoutCounts[playerId];

  if (timeoutCount >= MAX_TIMEOUTS) {
    const winnerId = room.players.find((id) => id !== playerId);
    io.to(roomId).emit("player_timeout", {
      timedOutPlayerId: playerId,
      nextPlayerId: winnerId,
      timeoutCount,
      turnEndsAt: Date.now(),
    });
    io.to(roomId).emit("player_forfeited", {
      roomId,
      forfeitedPlayerId: playerId,
      winnerPlayerId: winnerId,
      reason: "timeout",
    });
    await endMatch(roomId, winnerId, playerId, room.scores[winnerId] || 0, room.scores[playerId] || 0);
    delete rooms[roomId];
    return;
  }

  const validMoves = getValidMoves(room);
  if (validMoves.length === 0) {
    const p1 = room.players[0];
    const p2 = room.players[1];
    const winnerId = (room.scores[p1] || 0) >= (room.scores[p2] || 0) ? p1 : p2;
    const loserId = winnerId === p1 ? p2 : p1;
    io.to(roomId).emit("player_forfeited", {
      roomId,
      forfeitedPlayerId: loserId,
      winnerPlayerId: winnerId,
      reason: "timeout",
    });
    await endMatch(roomId, winnerId, loserId, room.scores[winnerId] || 0, room.scores[loserId] || 0);
    delete rooms[roomId];
    return;
  }

  const randomMove = validMoves[Math.floor(Math.random() * validMoves.length)];
  const exactMove = {
    from: normalizeGridPoint(randomMove.from),
    to: normalizeGridPoint(randomMove.to),
    playerId,
  };
  room.lines.push(exactMove);
  const boxCompleted = checkForBoxCompletion(room, exactMove);

  io.to(roomId).emit("receive_move", {
    move: exactMove,
    playerId,
    boxCompleted,
    scores: room.scores,
    isTimeout: true,
  });

  if (!boxCompleted) {
    room.currentPlayer = room.players.find((id) => id !== playerId);
  }

  const nextTurnEndsAt = Date.now() + TURN_DURATION_MS;
  io.to(roomId).emit("player_timeout", {
    timedOutPlayerId: playerId,
    nextPlayerId: room.currentPlayer,
    timeoutCount,
    turnEndsAt: nextTurnEndsAt,
  });
  scheduleTurnTimer(roomId);
}

// The core box completion checker (REPLACE the existing placeholder function)
/*function checkForBoxCompletion(room, move) {
  let newBoxCompleted = false;
  const allLines = room.lines;
  const playerId = move.playerId;

  // Initialize completedBoxes tracker
  if (!room.completedBoxes) {
    room.completedBoxes = [];
  }

  for (let i = 0; i < GRID_SIZE - 1; i++) {
    for (let j = 0; j < GRID_SIZE - 1; j++) {
      const cornerX = i * SPACING;
      const cornerY = j * SPACING;

      const boxIdentifier = `${cornerX},${cornerY}`;

      // Check if this box has already been scored
      if (room.completedBoxes.includes(boxIdentifier)) {
        continue;
      }

      // Define the 4 corner points
      const topLeft = { x: cornerX, y: cornerY };
      const topRight = { x: cornerX + SPACING, y: cornerY };
      const bottomLeft = { x: cornerX, y: cornerY + SPACING };
      const bottomRight = { x: cornerX + SPACING, y: cornerY + SPACING };

      // Check if all four sides are drawn
      const side1 = isLineDrawn(allLines, topLeft, topRight);
      const side2 = isLineDrawn(allLines, topRight, bottomRight);
      const side3 = isLineDrawn(allLines, bottomRight, bottomLeft);
      const side4 = isLineDrawn(allLines, bottomLeft, topLeft);

      if (side1 && side2 && side3 && side4) {
        // Box is completed!
        room.scores[playerId] = (room.scores[playerId] || 0) + 1; // Update score
        room.completedBoxes.push(boxIdentifier); // Mark as scored
        newBoxCompleted = true;
      }
    }
  }

  return newBoxCompleted;
} */ // new code add 10/8
// this code is older but it works
//23/9

io.on("connection", (socket) => {
  console.log("New client connected:", socket.id);

  // ── Register user for presence tracking ──────────────────────────────────
  socket.on("register_user", async (userId) => {
    if (!userId) return;
    const userIdStr = userId.toString();
    registerConnectedUser(userIdStr, socket.id);
    socket.data.userId = userIdStr;
    console.log(`👤 User registered: ${userIdStr} (Socket ID: ${socket.id})`);

    // Notify friends that this user came online & send initial online friend list to this socket
    try {
      let player = await Player.findOne({ userId: userIdStr }).populate('friends');
      if (!player && mongoose.isValidObjectId(userIdStr)) {
        player = await Player.findById(userIdStr).populate('friends');
      }

      if (player) {
        if (player.userId) registerConnectedUser(player.userId.toString(), socket.id);
        if (player._id) registerConnectedUser(player._id.toString(), socket.id);

        const onlineIdsForUser = [];

        if (player.friends && player.friends.length > 0) {
          player.friends.forEach((friend) => {
            const friendUserId = friend.userId?.toString();
            const friendPlayerId = friend._id?.toString();
            const isFriendOnline = (friendUserId && isUserConnected(friendUserId)) ||
                                   (friendPlayerId && isUserConnected(friendPlayerId));

            if (isFriendOnline) {
              if (friendUserId) onlineIdsForUser.push(friendUserId);
              if (friendPlayerId) onlineIdsForUser.push(friendPlayerId);

              const onlinePayload = {
                userId: player.userId?.toString() || userIdStr,
                playerId: player._id?.toString(),
                username: player.username,
              };
              if (friendUserId) emitToUser(friendUserId, 'friend_online', onlinePayload);
              if (friendPlayerId) emitToUser(friendPlayerId, 'friend_online', onlinePayload);
            }
          });
        }

        // Send this newly connected socket its online friends immediately
        socket.emit('online_friends_list', { onlineIds: onlineIdsForUser });
      }
    } catch (e) {
      console.error('Presence register error:', e);
    }
  });

  // Helper to fetch standardized player profile payload for matchmaking and rooms
  async function getPlayerPayload(userIdOrObjId) {
    if (!userIdOrObjId) return null;
    const idStr = userIdOrObjId.toString();
    let profile = await Player.findOne({ userId: idStr });
    if (!profile && mongoose.isValidObjectId(idStr)) {
      profile = await Player.findById(idStr);
    }
    if (!profile) {
      return {
        id: idStr,
        userId: idStr,
        _id: idStr,
        username: `Player_${idStr.slice(-4)}`,
        coins: 5000,
        diamonds: 25,
        wins: 0,
        losses: 0,
        level: 1,
        xp: 0,
        averageScore: 0,
        totalScore: 0,
        gamesPlayed: 0,
        profileImage: '',
      };
    }
    if (profile) {
      normalizePlayerXP(profile);
    }
    return {
      id: profile.userId ? profile.userId.toString() : profile._id.toString(),
      userId: profile.userId ? profile.userId.toString() : profile._id.toString(),
      _id: profile._id.toString(),
      username: profile.username || 'Player',
      coins: profile.coins ?? 5000,
      diamonds: profile.diamonds ?? 25,
      wins: profile.wins ?? 0,
      losses: profile.losses ?? 0,
      level: profile.level ?? 1,
      xp: profile.xp ?? 0,
      targetXP: getXPTarget(profile.level ?? 1),
      averageScore: profile.averageScore ?? 0,
      totalScore: profile.totalScore ?? 0,
      gamesPlayed: profile.gamesPlayed ?? 0,
      profileImage: profile.profileImage ?? '',
    };
  }

  // ── Private Room Creation & Joining ──────────────────────────────────────────
  socket.on("create_room", (data) => {
    const roomId = typeof data === "object" && data !== null ? data.roomId : data;
    const userId = typeof data === "object" && data !== null ? (data.userId || socket.data?.userId) : socket.data?.userId;
    const entryFee = typeof data === "object" && data !== null ? (data.entryFee || 100) : 100;
    const gridSize = typeof data === "object" && data !== null
      ? ([4, 5, 6].includes(Number(data.gridSize)) ? Number(data.gridSize) : GRID_SIZE)
      : GRID_SIZE;

    if (!roomId) {
      return socket.emit("error", "Room ID is required");
    }

    const hostIdStr = userId ? userId.toString() : socket.id;

    rooms[roomId] = {
      roomId,
      isPrivate: true,
      players: [hostIdStr],
      socketIds: [socket.id],
      entryFee,
      gridSize,
      lines: [],
      scores: { [hostIdStr]: 0 },
      completedBoxes: [],
      createdAt: Date.now(),
      timeoutCounts: {},
    };
    socket.join(roomId);
    console.log(`🏠 Private room created: ${roomId} by user ${hostIdStr} (Socket ID: ${socket.id})`);
    socket.emit("room_created", { roomId, entryFee, gridSize });
  });

  socket.on("join_room", async (data) => {
    const roomId = typeof data === "object" && data !== null ? data.roomId : data;
    const userId = typeof data === "object" && data !== null ? (data.userId || socket.data?.userId) : socket.data?.userId;

    if (!roomId) {
      return socket.emit("error", "Room code is required");
    }

    const room = rooms[roomId];
    if (!room) {
      console.log(`❌ Room not found: ${roomId}. Active rooms:`, Object.keys(rooms));
      return socket.emit("error", "Room not found or expired");
    }

    const joinerIdStr = userId ? userId.toString() : socket.id;

    if (room.players.length >= 2 && !room.players.includes(joinerIdStr)) {
      console.log(`❌ Room full: ${roomId}`);
      return socket.emit("error", "Room is already full");
    }

    if (!room.players.includes(joinerIdStr)) {
      room.players.push(joinerIdStr);
    }
    if (!room.socketIds.includes(socket.id)) {
      room.socketIds.push(socket.id);
    }
    socket.join(roomId);
    console.log(`👥 Player joined room ${roomId}: ${joinerIdStr} (Socket ID: ${socket.id}). Total players: ${room.players.length}`);

    if (room.players.length === 2) {
      if (room.tossIssued) return;
      const [hostId, guestId] = room.players;
      const startingIndex = require("crypto").randomInt(2);
      const startingPlayerId = room.players[startingIndex];
      room.tossIssued = true;
      room.toss = {
        tossId: `${roomId}-${Date.now()}`,
        startingPlayerId,
      };
      room.currentPlayer = startingPlayerId;
      room.scores = { [hostId]: 0, [guestId]: 0 };

      const hostPayload = await getPlayerPayload(hostId);
      const guestPayload = await getPlayerPayload(guestId);

      const hostSocketId = room.socketIds[0];
      const guestSocketId = room.socketIds[1] || socket.id;

      const hostStartPayload = {
        roomId,
        opponent: guestPayload,
        youStart: hostId === startingPlayerId,
        gridSize: room.gridSize,
        toss: room.toss,
      };

      const guestStartPayload = {
        roomId,
        opponent: hostPayload,
        youStart: guestId === startingPlayerId,
        gridSize: room.gridSize,
        toss: room.toss,
      };

      // Emit to direct socket connections
      if (hostSocketId) io.to(hostSocketId).emit("start_game", hostStartPayload);
      if (guestSocketId) io.to(guestSocketId).emit("start_game", guestStartPayload);

      // Also emit via user presence mapping in case sockets reconnected
      emitToUser(hostId, "start_game", hostStartPayload);
      emitToUser(guestId, "start_game", guestStartPayload);

      console.log(`🎮 MATCH STARTED in room ${roomId}: ${hostId} vs ${guestId}`);
    }
  });

  socket.on("coin_toss_complete", ({ roomId, tossId } = {}) => {
    const room = rooms[roomId];
    if (!room || !room.toss || room.toss.tossId !== tossId || room.tossCompleted) {
      return;
    }
    room.tossCompleted = true;
    io.to(roomId).emit("turn_update", {
      currentPlayer: room.currentPlayer,
      turnEndsAt: Date.now() + TURN_DURATION_MS,
    });
    scheduleTurnTimer(roomId);
  });

  socket.on("cancel_match", ({ userId } = {}) => {
    const uid = userId?.toString() || socket.data?.userId?.toString();
    for (let i = waiting.length - 1; i >= 0; i--) {
      const client = waiting[i];
      if (
        client.id === socket.id ||
        (uid && client.userData?.userId?.toString() === uid)
      ) {
        waiting.splice(i, 1);
      }
    }
    for (const rid in rooms) {
      const room = rooms[rid];
      if (
        room &&
        room.isPrivate &&
        room.players?.length === 1 &&
        ((uid && room.players.includes(uid)) || room.socketIds?.includes(socket.id))
      ) {
        room.cancelled = true;
        if (room.invitedUserId) {
          emitToUser(room.invitedUserId, "game_invite_cancelled", { roomCode: rid });
        }
        delete rooms[rid];
      }
    }
    socket.emit("match_cancelled", { success: true });
  });

  socket.on("leave_room", (data) => {
    const roomId = typeof data === "object" && data !== null ? data.roomId : data;
    const uid = socket.data?.userId?.toString();
    for (let i = waiting.length - 1; i >= 0; i--) {
      const client = waiting[i];
      if (client.id === socket.id || (uid && client.userData?.userId?.toString() === uid)) {
        waiting.splice(i, 1);
      }
    }
    if (roomId && rooms[roomId]) {
      const room = rooms[roomId];
      console.log(`🚪 Player left room ${roomId}, cleaning up.`);
      room.cancelled = true;
      if (room.turnTimer) clearTimeout(room.turnTimer);
      if (room.invitedUserId) {
        emitToUser(room.invitedUserId, "game_invite_cancelled", { roomCode: roomId });
      }
      socket.leave(roomId);
      delete rooms[roomId];
    }
  });

  // 💡 COMPLETE WORKING MATCHMAKING SYSTEM
  socket.on("join_match", async (data) => {
    console.log("=== JOIN MATCH RECEIVED ===");
    console.log("Data:", data);

    const localUserId = data?.userId;
    const requestedGridSize = [4, 5, 6].includes(Number(data?.gridSize))
      ? Number(data.gridSize)
      : GRID_SIZE;
    const requestedEntryFee = [100, 500, 1000, 2500, 5000].includes(
      Number(data?.entryFee)
    )
      ? Number(data.entryFee)
      : 100;

    // --- 1. Validate User ID ---
    if (!localUserId) {
      console.log("❌ User ID missing in join_match data");
      return socket.emit("error", "User ID required for matchmaking");
    }

    try {
      // --- 2. Fetch Player Profile ---
      const localPlayerProfile = await Player.findOne({ userId: localUserId });
      
      if (!localPlayerProfile) {
        console.error(`❌ Profile not found for userId: ${localUserId}`);
        return socket.emit("error", "Player profile not found");
      }

      // Store user data
      socket.userData = {
        userId: localUserId,
        username: localPlayerProfile.username || `Player${localUserId.slice(-4)}`,
        gridSize: requestedGridSize,
        entryFee: requestedEntryFee,
      };
      socket.data.userId = localUserId;

      registerConnectedUser(localUserId, socket.id);
      if (localPlayerProfile._id) {
        registerConnectedUser(localPlayerProfile._id.toString(), socket.id);
      }

      console.log(`✅ Player joined matchmaking: ${socket.userData.username} (${localUserId})`);

      // Clean up any stale or disconnected sockets from the queue
      while (waiting.length > 0 && (!waiting[0].connected || waiting[0].disconnected)) {
        console.log(`🧹 Removing disconnected socket from waiting queue`);
        waiting.shift();
      }

      // If this exact socket is already waiting, re-confirm waiting without resetting position
      const sameSocketIndex = waiting.findIndex((client) => client.id === socket.id);
      if (sameSocketIndex !== -1) {
        socket.emit("waiting", { username: socket.userData.username });
        return;
      }

      // If an old socket with the same userId exists in queue, remove it
      const existingUserIndex = waiting.findIndex((client) => client.userData && client.userData.userId === localUserId);
      if (existingUserIndex !== -1) {
        console.log(`🧹 Removing stale socket for user ${localUserId}`);
        waiting.splice(existingUserIndex, 1);
      }

      // --- 3. Matchmaking Logic ---
      if (
        waiting.length > 0 &&
        waiting[0].userData.userId !== localUserId &&
        waiting[0].userData.entryFee === requestedEntryFee
      ) {
        const peerSocket = waiting.shift();
        const peerUserId = peerSocket.userData.userId;
        const peerUsername = peerSocket.userData.username;

        const peerPlayerProfile = await Player.findOne({ userId: peerUserId });

        // Create unique room
        const roomId = `room-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`;
        const roomGridSize = peerSocket.userData?.gridSize || requestedGridSize;
        
        // Create room with proper structure
        const startingIndex = require("crypto").randomInt(2);
        const startingPlayerId = [peerUserId, localUserId][startingIndex];
        rooms[roomId] = {
          players: [peerUserId, localUserId],
          currentPlayer: startingPlayerId,
          lines: [],
          scores: { [peerUserId]: 0, [localUserId]: 0 },
          completedBoxes: [],
          gridSize: roomGridSize,
          entryFee: requestedEntryFee,
          createdAt: Date.now(),
          isFinished: false,
          cleanupTimer: null,
          timeoutCounts: {},
          tossIssued: true,
          toss: {
            tossId: `${roomId}-${Date.now()}`,
            startingPlayerId,
          },
        };

        // Join both players to room
        socket.join(roomId);
        peerSocket.join(roomId);

        console.log(`🎮 MATCH FOUND: ${socket.userData.username} vs ${peerUsername}`);
        console.log(`🏠 Room created: ${roomId}`);

        const peerPayload = peerPlayerProfile ? {
          id: peerUserId,
          userId: peerUserId,
          _id: peerPlayerProfile._id.toString(),
          username: peerUsername,
          coins: peerPlayerProfile.coins ?? 5000,
          diamonds: peerPlayerProfile.diamonds ?? 25,
          wins: peerPlayerProfile.wins ?? 0,
          losses: peerPlayerProfile.losses ?? 0,
          level: peerPlayerProfile.level ?? 1,
          xp: peerPlayerProfile.xp ?? 0,
          averageScore: peerPlayerProfile.averageScore ?? 0,
          totalScore: peerPlayerProfile.totalScore ?? 0,
          gamesPlayed: peerPlayerProfile.gamesPlayed ?? 0,
          profileImage: peerPlayerProfile.profileImage ?? '',
        } : { id: peerUserId, username: peerUsername };

        const localPayload = localPlayerProfile ? {
          id: localUserId,
          userId: localUserId,
          _id: localPlayerProfile._id.toString(),
          username: socket.userData.username,
          coins: localPlayerProfile.coins ?? 5000,
          diamonds: localPlayerProfile.diamonds ?? 25,
          wins: localPlayerProfile.wins ?? 0,
          losses: localPlayerProfile.losses ?? 0,
          level: localPlayerProfile.level ?? 1,
          xp: localPlayerProfile.xp ?? 0,
          averageScore: localPlayerProfile.averageScore ?? 0,
          totalScore: localPlayerProfile.totalScore ?? 0,
          gamesPlayed: localPlayerProfile.gamesPlayed ?? 0,
          profileImage: localPlayerProfile.profileImage ?? '',
        } : { id: localUserId, username: socket.userData.username };

        // Send start game to both players with full live opponent stats
        const startPayloadPeer = {
          roomId,
          opponent: localPayload,
          youStart: startingPlayerId === peerUserId,
          gridSize: roomGridSize,
          toss: rooms[roomId].toss,
        };
        const startPayloadLocal = {
          roomId,
          opponent: peerPayload,
          youStart: startingPlayerId === localUserId,
          gridSize: roomGridSize,
          toss: rooms[roomId].toss,
        };

        socket.emit("start_game", startPayloadLocal);
        peerSocket.emit("start_game", startPayloadPeer);

        emitToUser(peerUserId, "start_game", startPayloadPeer);
        emitToUser(localUserId, "start_game", startPayloadLocal);

      } else {
        // Add to waiting queue
        waiting.push(socket);
        console.log(`⏳ ${socket.userData.username} added to waiting queue`);
        socket.emit("waiting", { username: socket.userData.username });
      }

    } catch (error) {
      console.error("❌ Error in join_match:", error);
      socket.emit("error", "Server error during matchmaking");
    }
  });
  // server.js (Inside io.on("connection", ...) - REPLACE the existing socket.on("make_move", ...))
  //10/8
  /* socket.on("make_move", ({ roomId, move }) => {
    // 🛑 FIX 1: Add the check for isValidMove
    console.log("❌ INVALID MOVE - Basic validation failed:");
    console.log("  RoomId:", roomId);
    console.log("  Move:", JSON.stringify(move, null, 2));
    console.log("  From exists:", !!move?.from);
    console.log("  To exists:", !!move?.to);
    console.log("  PlayerId exists:", !!move?.playerId);

    if (!isValidMove(roomId, move)) {
      console.log("Invalid move received:", move);
      return socket.emit("move_error", {
        error: "Move data is incomplete or invalid.",
      });
    }
    const room = rooms[roomId]; // Step 1: Validate the player's turn.

    // Room existence check
    if (!room) {
      console.log("❌ ROOM NOT FOUND - Available rooms:", Object.keys(rooms));
      return socket.emit("move_error", { error: "Room not found" });
    }

    // Turn validation
    if (room.currentPlayer !== move.playerId) {
      console.log(
        "❌ WRONG TURN - Current player:",
        room.currentPlayer,
        "Moving player:",
        move.playerId
      );
      console.log("  Room players:", room.players);
      return socket.emit("move_error", { error: "It is not your turn" });
    }
    // Step 2: Validate the line to prevent duplicates (using robust helper).

    // ✅ SOLUTION: Duplicate check with logging
    const isDuplicate = isLineDrawn(room.lines, move.from, move.to);
    if (isDuplicate) {
      console.log("❌ DUPLICATE LINE - Existing lines:", room.lines.length);
      console.log("  Attempted line:", { from: move.from, to: move.to });

      // Debug: Show all existing lines
      room.lines.forEach((line, index) => {
        console.log(`  Line ${index}:`, { from: line.from, to: line.to });
      });

      return socket.emit("move_error", { error: "Line already drawn" });
    }
    // Step 3: If the move is valid, update the server's state.

    room.lines.push(move); // Server runs the game logic and updates room.scores internally
    const boxCompleted = checkForBoxCompletion(room, move); // Step 4: Broadcast the move to all players in the room.

    io.to(roomId).emit("receive_move", {
      move: move,
      playerId: move.playerId,
      boxCompleted: boxCompleted,
      scores: room.scores, // Send updated scores
    }); // Step 5: If no box was completed, change the turn.

    if (!boxCompleted) {
      const nextPlayerId = room.players.find((id) => id !== move.playerId);
      room.currentPlayer = nextPlayerId; // CRITICAL: Send turn update to tell clients whose turn it is now.
      io.to(roomId).emit("turn_update", {
        currentPlayer: room.currentPlayer,
      });
    }
  }); */ //10/8
  // Game completion
  // ✅ COMPLETE WORKING MOVE HANDLING SYSTEM
  socket.on("make_move", ({ roomId, move }) => {
    console.log("\n=== 🎯 MOVE RECEIVED ===");
    console.log("Room:", roomId);
    console.log("Player:", move.playerId);
    console.log("Move:", JSON.stringify(move));

    // --- 1. VALIDATION ---
    if (!roomId || !move || !move.from || !move.to || !move.playerId) {
      console.log("❌ Invalid move data");
      return socket.emit("move_error", { error: "Invalid move data" });
    }

    const room = rooms[roomId];
    if (!room) {
      console.log("❌ Room not found:", roomId);
      return socket.emit("move_error", { error: "Room not found" });
    }

    // --- 2. TURN VALIDATION ---
    if (room.currentPlayer !== move.playerId) {
      console.log("❌ Not player's turn. Current:", room.currentPlayer, "Moving:", move.playerId);
      return socket.emit("move_error", { error: "Not your turn" });
    }

    // --- 3. CONVERT TO EXACT GRID COORDINATES ---
    const exactMove = {
      from: normalizeGridPoint(move.from),
      to: normalizeGridPoint(move.to),
      playerId: move.playerId
    };

    if (!isValidGridLine(room, exactMove)) {
      return socket.emit("move_error", { error: "Invalid line" });
    }

    console.log("🔄 COORDINATE CONVERSION:");
    console.log("  Original -> From:", move.from);
    console.log("  Original -> To:", move.to);
    console.log("  Exact   -> From:", exactMove.from);
    console.log("  Exact   -> To:", exactMove.to);

    // --- 4. DUPLICATE LINE CHECK WITH EXACT COORDINATES ---
    const isDuplicate = room.lines.some(line => {
      const sameForward = line.from.x === exactMove.from.x && line.from.y === exactMove.from.y &&
                          line.to.x === exactMove.to.x && line.to.y === exactMove.to.y;
      const sameReverse = line.from.x === exactMove.to.x && line.from.y === exactMove.to.y &&
                          line.to.x === exactMove.from.x && line.to.y === exactMove.from.y;
      return sameForward || sameReverse;
    });

    if (isDuplicate) {
      console.log("❌ Line already exists");
      return socket.emit("move_error", { error: "Line already drawn" });
    }

    // --- 5. ADD EXACT MOVE ---
    room.lines.push(exactMove);
    room.timeoutCounts ||= {};
    room.timeoutCounts[move.playerId] = 0;
    console.log("✅ Move added. Total lines:", room.lines.length);

    // --- 6. CHECK BOX COMPLETION ---
    const boxCompleted = checkForBoxCompletion(room, exactMove);
    console.log("📦 Box completed:", boxCompleted);

    // --- 7. BROADCAST TO ALL PLAYERS ---
    io.to(roomId).emit("receive_move", {
      move: exactMove,
      playerId: move.playerId,
      boxCompleted: boxCompleted,
      scores: room.scores,
    });

    // --- 7. UPDATE TURN IF NEEDED ---
    if (!boxCompleted) {
      const nextPlayerId = room.players.find(id => id !== move.playerId);
      room.currentPlayer = nextPlayerId;
      
      io.to(roomId).emit("turn_update", {
        currentPlayer: room.currentPlayer,
        turnEndsAt: Date.now() + TURN_DURATION_MS,
      });
      scheduleTurnTimer(roomId);
      console.log("🔄 Turn changed to:", nextPlayerId);
    } else {
      console.log("🎉 Player gets another turn");
      scheduleTurnTimer(roomId);
    }

    console.log("✅ Move processed successfully\n");
  });

  socket.on("timeout_occurred", async ({ roomId, playerId }) => {
    console.log(`⏱️ TIMEOUT OCCURRED in Room: ${roomId}, Player: ${playerId}`);
    const room = rooms[roomId];
    if (!room) {
      console.log(`❌ Room not found: ${roomId}`);
      return;
    }

    // Validate that it's actually this player's turn and turn timer has actually elapsed
    if (room.currentPlayer !== playerId) {
      console.log(`❌ Timeout rejected. Current player is ${room.currentPlayer}, not ${playerId}`);
      return;
    }
    if (room.turnEndsAt && Date.now() < room.turnEndsAt - 1000) {
      console.log(`⏳ Early timeout ignored for ${playerId}`);
      return;
    }

    await handleTurnTimeout(roomId, playerId);
  });

  socket.on("rejoin_room", ({ roomId, playerId }) => {
    console.log(`🔄 Rejoin room request for ${roomId} by player ${playerId}`);
    const room = rooms[roomId];
    if (!room) {
      console.log(`❌ Rejoin failed: Room ${roomId} not found`);
      return socket.emit("error", "Room not found or game finished");
    }
    if (playerId) {
      const pidStr = playerId.toString();
      socket.data.userId = pidStr;
      registerConnectedUser(pidStr, socket.id);
    }
    if (room.cleanupTimer) {
      clearTimeout(room.cleanupTimer);
      room.cleanupTimer = null;
      console.log(`⏱️ Cancelled cleanup timer for room ${roomId}`);
    }
    socket.join(roomId);
    const otherPlayerId = (room.players || []).find(
      (id) => id.toString() !== playerId?.toString()
    );
    const opponentOnline = otherPlayerId ? isUserConnected(otherPlayerId) : false;
    socket.emit("game_state_sync", {
      roomId,
      lines: room.lines || [],
      scores: room.scores || {},
      completedBoxes: room.completedBoxes || [],
      currentPlayer: room.currentPlayer,
      players: room.players,
      gridSize: getRoomGridSize(room),
      turnEndsAt: room.turnEndsAt || 0,
      timeoutCounts: room.timeoutCounts || {},
      opponentOnline,
    });
    if (otherPlayerId) {
      socket.to(roomId).emit("opponent_reconnected", { playerId });
      emitToUser(otherPlayerId, "opponent_reconnected", { playerId });
    }
    console.log(`✅ Game state synced to rejoining player ${playerId}`);
  });

  socket.on("check_opponent_status", ({ roomId, playerId }) => {
    const room = rooms[roomId];
    if (!room) {
      return socket.emit("room_status_update", {
        roomId,
        exists: false,
        opponentOnline: false,
      });
    }
    if (playerId) {
      const pidStr = playerId.toString();
      socket.data.userId = pidStr;
      registerConnectedUser(pidStr, socket.id);
      socket.join(roomId);
    }
    const otherPlayerId = (room.players || []).find(
      (id) => id.toString() !== playerId?.toString()
    );
    const opponentOnline = otherPlayerId ? isUserConnected(otherPlayerId) : false;
    if (opponentOnline && room.cleanupTimer) {
      clearTimeout(room.cleanupTimer);
      room.cleanupTimer = null;
    }
    socket.emit("room_status_update", {
      roomId,
      exists: true,
      opponentOnline,
      currentPlayer: room.currentPlayer,
      turnEndsAt: room.turnEndsAt || 0,
      timeoutCounts: room.timeoutCounts || {},
      scores: room.scores || {},
      isFinished: !!room.isFinished,
    });
  });

  socket.on("send_chat", async ({ roomId, playerId, message, isPrivate }) => {
    const room = rooms[roomId];
    if (!room || room.isFinished) {
      console.log(`🚫 Chat blocked: Room ${roomId} does not exist or game is finished.`);
      return;
    }
    const sender = await findPlayerDoc(playerId);
    const opponentId = room.players.find((id) => id !== playerId);
    const receiver = await findPlayerDoc(opponentId);
    if (isPrivate) {
      const senderAllows = sender?.allowFreeText !== false;
      const receiverAllows = receiver?.allowFreeText !== false;
      const isBuddy = sender?.friends?.some((id) => id.toString() === receiver?._id?.toString());
      if (!senderAllows || !receiverAllows || !isBuddy) {
        return socket.emit("chat_error", { error: "Free text is only available between buddies." });
      }
    }
    if (sender?.blockedPlayers?.some((id) => id.toString() === receiver?._id?.toString()) ||
        receiver?.blockedPlayers?.some((id) => id.toString() === sender?._id?.toString())) {
      return socket.emit("chat_error", { error: "Chat is blocked." });
    }
    const messageId = `${Date.now()}-${Math.random().toString(36).substr(2, 9)}`;
    const timestamp = new Date().toISOString();
    console.log(`💬 CHAT in Room: ${roomId}, Player: ${playerId}, Message: ${message}, Private: ${!!isPrivate}, MsgID: ${messageId}`);
    const chatPayload = {
      messageId,
      playerId,
      message,
      isPrivate,
      timestamp,
    };

    // Broadcast to room and directly to both registered player sockets.
    // Direct delivery prevents one-way chat when a reconnect missed room join.
    io.to(roomId).emit("chat_message", chatPayload);
    for (const roomPlayerId of room.players || []) {
      emitToUser(roomPlayerId, "chat_message", chatPayload);
    }
    for (const socketId of room.socketIds || []) {
      io.to(socketId).emit("chat_message", chatPayload);
    }
  });

  // Buddy Request Events
  socket.on("send_buddy_request", async ({ roomId, fromPlayerId }) => {
    console.log(`👥 Buddy Request in Room: ${roomId}, From: ${fromPlayerId}`);

    try {
      const room = rooms[roomId];
      if (!room || !room.players) {
        console.log(`❌ Buddy request failed: Room ${roomId} not found`);
        return;
      }

      const recipientUserId = room.players.find(id => id !== fromPlayerId);
      if (!recipientUserId) {
        console.log(`❌ Buddy request failed: Recipient not found in room ${roomId}`);
        return;
      }

      const sender = await Player.findOne({ userId: fromPlayerId });
      const recipient = await Player.findOne({ userId: recipientUserId });
      if (!sender || !recipient) {
        console.log(`❌ Buddy request failed: Player profile(s) not found`);
        return;
      }
      if (sender.blockedPlayers?.some((id) => id.toString() === recipient._id.toString()) ||
          recipient.blockedPlayers?.some((id) => id.toString() === sender._id.toString())) {
        return socket.emit('buddy_request_failed', { reason: 'Player blocked.' });
      }

      const senderIdStr = sender._id.toString();
      const senderUserIdStr = fromPlayerId.toString();

      // Check if they are already buddies
      const alreadyBuddies = (recipient.friends || []).some(
        id => id.toString() === senderIdStr || id.toString() === senderUserIdStr
      );
      if (alreadyBuddies) {
        console.log(`ℹ️ Buddy request ignored: ${fromPlayerId} and ${recipientUserId} are already buddies`);
        return;
      }

      // Check if a request is already pending (Issue 5: do not re-trigger popup for existing pending request)
      const alreadyPending = (recipient.friendRequests || []).some(
        id => id.toString() === senderIdStr || id.toString() === senderUserIdStr
      );
      if (alreadyPending) {
        console.log(`ℹ️ Buddy request ignored: request from ${fromPlayerId} to ${recipientUserId} is already pending`);
        return;
      }

      // Persist friend request in recipient's DB list
      recipient.friendRequests.push(sender._id);
      await recipient.save();
      console.log(`💾 Persisted buddy request in DB: ${fromPlayerId} -> ${recipientUserId}`);

      // Broadcast ONCE to the room for quick heads-up popup
      io.to(roomId).emit("buddy_request_received", {
        fromPlayerId,
        senderUsername: sender.username,
        senderAvatar: sender.profileImage || '',
      });

      const senderPayload = {
        id: sender.userId ? sender.userId.toString() : fromPlayerId,
        userId: sender.userId ? sender.userId.toString() : fromPlayerId,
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
      };

      // Notify recipient's presence socket if connected (to update Requests tab badge instantly)
      const recipientUserIdStr = recipientUserId.toString();
      const recipientIdStr = recipient._id.toString();
      const requestPayload = {
        senderId: fromPlayerId,
        senderUsername: sender.username,
        sender: senderPayload,
      };
      emitToUser(recipientUserIdStr, "friend_request_received", requestPayload);
      emitToUser(recipientIdStr, "friend_request_received", requestPayload);
      console.log(`📡 Emitted friend_request_received to ${recipientUserIdStr} and ${recipientIdStr}`);
    } catch (e) {
      console.error("Error in send_buddy_request:", e);
    }
  });

  socket.on("accept_buddy_request", async ({ roomId, fromPlayerId }) => {
    console.log(`👥 Buddy Request ACCEPTED in Room: ${roomId}, From: ${fromPlayerId}`);
    io.to(roomId).emit("buddy_request_accepted", { fromPlayerId });

    try {
      const room = rooms[roomId];
      if (room && room.players) {
        const [p1, p2] = room.players;
        const player1 = await Player.findOne({ userId: p1 });
        const player2 = await Player.findOne({ userId: p2 });
        if (player1 && player2) {
          const p1IdStr = player1._id.toString();
          const p2IdStr = player2._id.toString();

          if (!player1.friends.some(id => id.toString() === p2IdStr)) {
            player1.friends.push(player2._id);
          }
          if (!player2.friends.some(id => id.toString() === p1IdStr)) {
            player2.friends.push(player1._id);
          }

          player1.friendRequests = (player1.friendRequests || []).filter(
            id => id.toString() !== p2IdStr
          );
          player2.friendRequests = (player2.friendRequests || []).filter(
            id => id.toString() !== p1IdStr
          );

          await player1.save();
          await player2.save();
          console.log(`🤝 Mutually saved buddies in DB for ${p1} and ${p2}`);

          const p2Payload = {
            friendId: p2.toString(),
            friendUsername: player2.username,
            friend: {
              id: p2.toString(),
              userId: p2.toString(),
              _id: p2IdStr,
              username: player2.username,
              profileImage: player2.profileImage || '',
              coins: player2.coins ?? 5000,
              diamonds: player2.diamonds ?? 25,
              wins: player2.wins ?? 0,
              losses: player2.losses ?? 0,
              level: player2.level ?? 1,
            }
          };

          const p1Payload = {
            friendId: p1.toString(),
            friendUsername: player1.username,
            friend: {
              id: p1.toString(),
              userId: p1.toString(),
              _id: p1IdStr,
              username: player1.username,
              profileImage: player1.profileImage || '',
              coins: player1.coins ?? 5000,
              diamonds: player1.diamonds ?? 25,
              wins: player1.wins ?? 0,
              losses: player1.losses ?? 0,
              level: player1.level ?? 1,
            }
          };

          // Emit to both users' presence sockets
          emitToUser(p1.toString(), "friend_request_accepted", p2Payload);
          emitToUser(p1IdStr, "friend_request_accepted", p2Payload);
          emitToUser(p2.toString(), "friend_request_accepted", p1Payload);
          emitToUser(p2IdStr, "friend_request_accepted", p1Payload);
        }
      }
    } catch (e) {
      console.error("Error persisting mutual buddy on accept:", e);
    }
  });

  socket.on("reject_buddy_request", async ({ roomId, fromPlayerId }) => {
    console.log(`👥 Buddy Request REJECTED in Room: ${roomId}, From: ${fromPlayerId}`);
    io.to(roomId).emit("buddy_request_rejected", { fromPlayerId });

    // Also remove the request from recipient's DB list if rejected
    try {
      const room = rooms[roomId];
      if (room && room.players) {
        const recipientUserId = room.players.find(id => id !== fromPlayerId);
        if (recipientUserId) {
          const sender = await Player.findOne({ userId: fromPlayerId });
          const recipient = await Player.findOne({ userId: recipientUserId });
          if (sender && recipient) {
            recipient.friendRequests = recipient.friendRequests.filter(
              id => id.toString() !== sender._id.toString()
            );
            await recipient.save();
            console.log(`💾 Removed buddy request from DB on rejection: ${fromPlayerId} -> ${recipientUserId}`);
          }
        }
      }
    } catch (e) {
      console.error("Error removing buddy request on rejection:", e);
    }
  });

  // ── Rematch Events ────────────────────────────────────────────────────────
  socket.on('rematch_request', ({ roomId, fromPlayerId }) => {
    console.log(`🔄 Rematch request in room: ${roomId} from ${fromPlayerId}`);
    io.to(roomId).emit('rematch_request', { fromPlayerId });
  });

  socket.on('rematch_accepted', async ({ roomId, fromPlayerId }) => {
    console.log(`✅ Rematch accepted in room: ${roomId}`);
    const room = rooms[roomId];
    if (room) {
      const fee = Number(room.entryFee || 100);
      const players = await Promise.all(room.players.map(findPlayerDoc));
      if (players.some((player) => !player || (player.coins || 0) < fee)) {
        io.to(roomId).emit('rematch_declined', { reason: 'Not enough coins.' });
        return;
      }
      room.isFinished = false;
      room.outcomeProcessed = false;
      // Reset room state for a fresh game
      room.lines = [];
      room.completedBoxes = [];
      const [p1, p2] = room.players;
      room.scores = { [p1]: 0, [p2]: 0 };
      // Swap who starts (loser starts rematch)
      room.currentPlayer = fromPlayerId;
      room.timeoutCounts = {};
      io.to(roomId).emit('rematch_start', {
        roomId,
        firstPlayer: fromPlayerId,
      });
      io.to(roomId).emit('turn_update', { currentPlayer: fromPlayerId });
      scheduleTurnTimer(roomId);
    }
  });

  socket.on('rematch_declined', ({ roomId }) => {
    io.to(roomId).emit('rematch_declined');
  });

  // ── Game Invite Events ────────────────────────────────────────────────────
  socket.on('send_game_invite', async (data) => {
    const { fromUserId, fromUsername, fromAvatar, toUserId, roomCode, entryFee } = data || {};
    console.log(`🎮 Game invite from ${fromUsername} (${fromUserId}) to ${toUserId} (Room: ${roomCode})`);

    if (!roomCode || !fromUserId || !toUserId) {
      return socket.emit('game_invite_failed', { reason: 'Invalid invite data' });
    }

    const sender = await findPlayerDoc(fromUserId);
    const receiver = await findPlayerDoc(toUserId);
    if (sender?.blockedPlayers?.some((id) => id.toString() === receiver?._id?.toString()) ||
        receiver?.blockedPlayers?.some((id) => id.toString() === sender?._id?.toString())) {
      return socket.emit('game_invite_failed', { reason: 'Invite blocked.' });
    }

    // Register host room
    rooms[roomCode] = {
      roomId: roomCode,
      isPrivate: true,
      invitedUserId: toUserId.toString(),
      cancelled: false,
      players: [fromUserId.toString()],
      socketIds: [socket.id],
      entryFee: entryFee || 100,
      lines: [],
      scores: {},
      completedBoxes: [],
      createdAt: Date.now(),
      gridSize: GRID_SIZE,
      timeoutCounts: {},
    };
    socket.join(roomCode);

    const invitePayload = {
      fromUserId: fromUserId.toString(),
      fromUsername: fromUsername || 'Buddy',
      fromAvatar: fromAvatar || '',
      roomCode,
      entryFee: entryFee || 100,
      timestamp: Date.now(),
    };

    // Emit to all registered IDs for target user (userId, _id, and raw toUserId)
    const targetIds = new Set([
      toUserId.toString(),
      ...(receiver?.userId ? [receiver.userId.toString()] : []),
      ...(receiver?._id ? [receiver._id.toString()] : []),
    ]);
    for (const tid of targetIds) {
      emitToUser(tid, 'game_invite_received', invitePayload);
    }
    socket.emit('game_invite_sent', { roomCode, toUserId });
  });

  // Alias for backward compatibility
  socket.on('game_invite', async (data) => {
    const { fromUserId, fromUsername, fromAvatar, toUserId, roomCode, entryFee } = data || {};
    console.log(`🎮 game_invite alias from ${fromUsername} to ${toUserId}`);
    if (toUserId) {
      if (roomCode && fromUserId && !rooms[roomCode]) {
        rooms[roomCode] = {
          roomId: roomCode,
          isPrivate: true,
          players: [fromUserId.toString()],
          socketIds: [socket.id],
          entryFee: entryFee || 100,
          lines: [],
          scores: {},
          completedBoxes: [],
          createdAt: Date.now(),
        };
        socket.join(roomCode);
      }
      emitToUser(toUserId.toString(), 'game_invite_received', {
        fromUserId,
        fromUsername,
        fromAvatar,
        roomCode,
        entryFee: entryFee || 100,
        timestamp: Date.now(),
      });
    }
  });

  socket.on('accept_game_invite', async (data) => {
    const { roomCode, userId, fromUserId } = data || {};
    console.log(`🤝 Game invite ACCEPTED by ${userId} for room ${roomCode} from ${fromUserId}`);

    const room = rooms[roomCode];
    if (!room || room.cancelled || room.players.length >= 2) {
      socket.emit('game_invite_cancelled', { roomCode });
      return socket.emit('error', 'Game invite was cancelled or expired.');
    }

    const joinerIdStr = userId ? userId.toString() : socket.data.userId;
    if (!room.players.includes(joinerIdStr)) {
      room.players.push(joinerIdStr);
    }
    if (!room.socketIds.includes(socket.id)) {
      room.socketIds.push(socket.id);
    }
    socket.join(roomCode);

    if (room.players.length === 2) {
      const [hostId, guestId] = room.players;
      room.currentPlayer = hostId;
      room.scores = { [hostId]: 0, [guestId]: 0 };

      const hostPayload = await getPlayerPayload(hostId);
      const guestPayload = await getPlayerPayload(guestId);

      const hostSocketId = room.socketIds[0];
      const guestSocketId = room.socketIds[1] || socket.id;

      const hostStartPayload = {
        roomId: roomCode,
        opponent: guestPayload,
        youStart: true,
        gridSize: room.gridSize,
      };
      const guestStartPayload = {
        roomId: roomCode,
        opponent: hostPayload,
        youStart: false,
        gridSize: room.gridSize,
      };

      if (hostSocketId) io.to(hostSocketId).emit('start_game', hostStartPayload);
      if (guestSocketId) io.to(guestSocketId).emit('start_game', guestStartPayload);
      emitToUser(hostId, 'start_game', hostStartPayload);
      emitToUser(guestId, 'start_game', guestStartPayload);

      io.to(roomCode).emit('turn_update', {
        currentPlayer: hostId,
        turnEndsAt: Date.now() + TURN_DURATION_MS,
      });
      scheduleTurnTimer(roomCode);

      console.log(`🎮 MATCH STARTED via Invite: ${hostId} vs ${guestId} in ${roomCode}`);
    }
  });

  socket.on('decline_game_invite', (data) => {
    const { roomCode, fromUserId, reason } = data || {};
    console.log(`❌ Game invite DECLINED for room ${roomCode} from ${fromUserId}`);
    if (fromUserId) {
      emitToUser(fromUserId.toString(), 'game_invite_declined', {
        roomCode,
        reason: reason || "Can't play this time.",
      });
    }
    if (roomCode && rooms[roomCode]) {
      rooms[roomCode].cancelled = true;
      delete rooms[roomCode];
    }
  });

  socket.on('cancel_game_invite', (data) => {
    const { roomCode, toUserId } = data || {};
    console.log(`🚫 Game invite CANCELLED for room ${roomCode} to ${toUserId}`);
    const targetUserId = toUserId || rooms[roomCode]?.invitedUserId;
    if (targetUserId) {
      emitToUser(targetUserId.toString(), 'game_invite_cancelled', { roomCode });
    }
    if (roomCode && rooms[roomCode]) {
      rooms[roomCode].cancelled = true;
      delete rooms[roomCode];
    }
  });

  socket.on(
    "game_over",
    async ({ roomId, winnerId, loserId, winnerScore, loserScore }) => {
      await endMatch(roomId, winnerId, loserId, winnerScore, loserScore);
    },
  );

  // ── Forfeit / Quit Game Event ─────────────────────────────────────────────
  socket.on("forfeit_game", async ({ roomId, playerId }) => {
    console.log(`🏳️ Player ${playerId} forfeited match in Room ${roomId}`);
    const room = rooms[roomId];
    if (room && room.players) {
      const winnerId = room.players.find(id => id !== playerId);
      const loserId = playerId;

      // Broadcast distinct forfeit event to the room immediately
      io.to(roomId).emit("player_forfeited", {
        roomId,
        forfeitedPlayerId: loserId,
        winnerPlayerId: winnerId,
      });

      await endMatch(roomId, winnerId, loserId, 0, 0);

      delete rooms[roomId];
    }
  });

  // Disconnection handling
  socket.on("disconnect", () => {
    console.log("Client disconnected:", socket.id);
    const userId = socket.data?.userId ? socket.data.userId.toString() : null;

    // Remove this socket from tracking
    if (userId) {
      removeConnectedUser(userId, socket.id);

      // If user has no active sockets left, notify friends that they went offline
      if (!isUserConnected(userId)) {
        console.log(`👤 User went offline: ${userId}`);

        Player.findOne({ userId }).populate('friends').then((player) => {
          if (player && player.friends) {
            if (player._id) removeConnectedUser(player._id.toString(), socket.id);
            player.friends.forEach((friend) => {
              const friendUserId = friend.userId?.toString();
              const friendPlayerId = friend._id?.toString();
              if (friendUserId && isUserConnected(friendUserId)) {
                emitToUser(friendUserId, 'friend_offline', { userId });
              } else if (friendPlayerId && isUserConnected(friendPlayerId)) {
                emitToUser(friendPlayerId, 'friend_offline', { userId });
              }
            });
          }
        }).catch((e) => console.error("Error notifying friends on disconnect:", e));
      }
    }

    // Remove from waiting list (both by socket.id and userId)
    for (let i = waiting.length - 1; i >= 0; i--) {
      const client = waiting[i];
      if (client.id === socket.id || (userId && client.userData?.userId?.toString() === userId)) {
        waiting.splice(i, 1);
      }
    }

    // Clean up rooms
    for (const roomId in rooms) {
      const room = rooms[roomId];
      if (room && room.players) {
        if (room.players.length === 1 && ((userId && room.players.includes(userId)) || room.socketIds?.includes(socket.id))) {
          room.cancelled = true;
          if (room.invitedUserId) {
            emitToUser(room.invitedUserId, "game_invite_cancelled", { roomCode: roomId });
          }
          delete rooms[roomId];
          continue;
        }
        if (userId && room.players.includes(userId)) {
          console.log(`🔌 Player ${userId} in Room ${roomId} disconnected.`);
          io.to(roomId).emit("opponent_disconnected", { playerId: userId });
          const otherPlayerId = room.players.find((id) => id !== userId);
          if (otherPlayerId) {
            emitToUser(otherPlayerId, "opponent_disconnected", { playerId: userId });
          }

          if (room.isFinished) {
            console.log(`🧹 Room ${roomId} is finished. Deleting.`);
            if (room.cleanupTimer) clearTimeout(room.cleanupTimer);
            delete rooms[roomId];
          } else if (!room.cleanupTimer) {
            console.log(`⏱️ Starting ${DISCONNECT_GRACE_MS / 1000}-second grace period for room ${roomId}`);
            room.cleanupTimer = setTimeout(async () => {
              const activePlayers = room.players.filter(id => isUserConnected(id));
              if (activePlayers.length === 1) {
                const winnerId = activePlayers[0];
                const loserId = room.players.find(id => id !== winnerId);
                io.to(roomId).emit("player_timeout", {
                  timedOutPlayerId: loserId,
                  nextPlayerId: winnerId,
                  timeoutCount: MAX_TIMEOUTS,
                  turnEndsAt: Date.now(),
                });
                io.to(roomId).emit("player_forfeited", {
                  roomId,
                  forfeitedPlayerId: loserId,
                  winnerPlayerId: winnerId,
                  reason: "disconnect_timeout",
                });
                await endMatch(roomId, winnerId, loserId, room.scores[winnerId] || 0, room.scores[loserId] || 0);
                delete rooms[roomId];
              } else if (activePlayers.length === 0) {
                console.log(`🧹 Room ${roomId} remains available for reconnect.`);
                room.cleanupTimer = null;
              } else {
                room.cleanupTimer = null;
              }
            }, DISCONNECT_GRACE_MS);
          }
        }
      }
    }
  });
});

//23/9
//uper code is working
// ... existing imports and code ...
/*
// Helper function to check box completion
function checkForBoxCompletion(room, move) {
  // Implement your box completion logic here
  // Return true if box was completed
  return false;
}
*/ //*/
// line mismatch ka issu he
//uper vale code me

// server.js (REPLACE the entire function checkForBoxCompletion)

function checkForBoxCompletion(room, move) {
  console.log("🎯 Checking boxes for move by player:", move.playerId);

  let newBoxCompleted = false;
  const allLines = room.lines;
  const playerId = move.playerId;
  const boxSize = getRoomGridSize(room) - 1;

  if (!room.completedBoxes) {
    room.completedBoxes = [];
  }

  // Iterate over every possible box on the grid
  for (let i = 0; i < boxSize; i++) {
    for (let j = 0; j < boxSize; j++) {
      // Define the box's top-left coordinate (e.g., 0, 100, 200...)
      const cornerX = i * SPACING;
      const cornerY = j * SPACING;

      const boxIdentifier = `${cornerX},${cornerY}`;

      const alreadyCompleted = room.completedBoxes.some(box => box.boxId === boxIdentifier);
      if (alreadyCompleted) {
        continue;
      }

      // Define the 4 corner points (relying on isLineDrawn's tolerance)
      const topLeft = { x: cornerX, y: cornerY };
      const topRight = { x: cornerX + SPACING, y: cornerY };
      const bottomLeft = { x: cornerX, y: cornerY + SPACING };
      const bottomRight = { x: cornerX + SPACING, y: cornerY + SPACING };

      // Check if all four sides are drawn using the robust isLineDrawn helper
      const side1_Top = isLineDrawn(allLines, topLeft, topRight);
      const side2_Right = isLineDrawn(allLines, topRight, bottomRight);
      const side3_Bottom = isLineDrawn(allLines, bottomRight, bottomLeft);
      const side4_Left = isLineDrawn(allLines, bottomLeft, topLeft);

      if (side1_Top && side2_Right && side3_Bottom && side4_Left) {
        // Box is completed!
        room.scores[playerId] = (room.scores[playerId] || 0) + 1; // Update score
        room.completedBoxes.push({ boxId: boxIdentifier, playerId: playerId }); // Mark as scored with player ID
        newBoxCompleted = true;
        console.log(`  🎉 BOX COMPLETED at [${i},${j}] by ${playerId}`);
      }
    }
  }

  return newBoxCompleted;
}

app.use("/api/games", gameRoutes);
app.use("/api/players", playerRoutes);

// ── GET /api/players/online-friends ──────────────────────────────────────────
app.get('/api/players/online-friends', async (req, res) => {
  const authHeader = req.headers['authorization'];
  if (!authHeader?.startsWith('Bearer ')) return res.status(401).json({ message: 'Token required' });
  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    let player = await Player.findOne({ userId: decoded.userId }).populate('friends');
    if (!player && mongoose.isValidObjectId(decoded.userId)) {
      player = await Player.findById(decoded.userId).populate('friends');
    }
    if (!player) return res.status(404).json({ onlineIds: [] });
    const onlineIds = [];
    if (player.friends) {
      for (const friend of player.friends) {
        const fUserId = friend.userId?.toString();
        const fPlayerId = friend._id?.toString();
        const isOnline = (fUserId && isUserConnected(fUserId)) || (fPlayerId && isUserConnected(fPlayerId));
        if (isOnline) {
          if (fUserId) onlineIds.push(fUserId);
          if (fPlayerId) onlineIds.push(fPlayerId);
        }
      }
    }
    res.json({ onlineIds });
  } catch (e) {
    res.status(401).json({ message: 'Invalid token' });
  }
});

function dailyRewardCalendarDay(date, timezoneOffsetMinutes) {
  const localTime = new Date(date.getTime() + timezoneOffsetMinutes * 60 * 1000);
  return Date.UTC(
    localTime.getUTCFullYear(),
    localTime.getUTCMonth(),
    localTime.getUTCDate()
  );
}

// ── Daily reward status and claim ────────────────────────────────────────────
app.get('/api/players/daily-reward', async (req, res) => {
  const authHeader = req.headers['authorization'];
  if (!authHeader?.startsWith('Bearer ')) return res.status(401).json({ message: 'Token required' });
  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const player = await Player.findOne({ userId: decoded.userId });
    if (!player) return res.status(404).json({ message: 'Player not found' });

    const rawOffset = Number(req.query.timezoneOffsetMinutes);
    const timezoneOffsetMinutes = Number.isFinite(rawOffset)
      ? Math.max(-840, Math.min(840, rawOffset))
      : 0;
    const today = dailyRewardCalendarDay(new Date(), timezoneOffsetMinutes);
    const lastClaimDay = player.lastClaimedAt
      ? dailyRewardCalendarDay(new Date(player.lastClaimedAt), timezoneOffsetMinutes)
      : null;
    const claimedToday = lastClaimDay === today;
    const consecutiveDay = lastClaimDay === today - 24 * 60 * 60 * 1000;
    const streakDay = claimedToday
      ? Math.min(player.dailyStreak || 1, 7)
      : consecutiveDay
        ? Math.min((player.dailyStreak || 0) + 1, 7)
        : 1;
    const dayRewards = [50, 75, 100, 125, 150, 200, 0];

    res.json({
      canClaim: !claimedToday,
      streakDay,
      coinsReward: dayRewards[streakDay - 1],
      diamondsReward: streakDay === 7 ? 1 : 0,
    });
  } catch (e) {
    console.error('Daily reward status error:', e);
    res.status(500).json({ message: 'Server error' });
  }
});

app.patch('/api/players/daily-reward', async (req, res) => {
  const authHeader = req.headers['authorization'];
  if (!authHeader?.startsWith('Bearer ')) return res.status(401).json({ message: 'Token required' });
  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const player = await Player.findOne({ userId: decoded.userId });
    if (!player) return res.status(404).json({ message: 'Player not found' });

    const rawOffset = Number(req.body.timezoneOffsetMinutes);
    const timezoneOffsetMinutes = Number.isFinite(rawOffset)
      ? Math.max(-840, Math.min(840, rawOffset))
      : 0;
    const now = new Date();
    const today = dailyRewardCalendarDay(now, timezoneOffsetMinutes);

    if (player.lastClaimedAt) {
      const lastClaimDay = dailyRewardCalendarDay(
        new Date(player.lastClaimedAt),
        timezoneOffsetMinutes
      );
      if (lastClaimDay === today) {
        return res.status(400).json({ message: 'Already claimed today', alreadyClaimed: true });
      }
      // Check if streak should continue or reset
      if (today - lastClaimDay === 24 * 60 * 60 * 1000) {
        player.dailyStreak = (player.dailyStreak || 0) + 1;
      } else {
        player.dailyStreak = 1; // Streak broken, restart
      }
    } else {
      player.dailyStreak = 1;
    }

    // Cap streak display at 7, reward escalates
    const streakDay = Math.min(player.dailyStreak, 7);
    const dayRewards = [50, 75, 100, 125, 150, 200, 1]; // Day 7 gives 1 diamond
    const coinsAwarded = streakDay < 7 ? dayRewards[streakDay - 1] : 0;
    const diamondsAwarded = streakDay === 7 ? 1 : 0;

    player.coins += coinsAwarded;
    player.diamonds += diamondsAwarded;
    player.lastClaimedAt = now;
    await player.save();

    res.json({
      success: true,
      coinsAwarded,
      diamondsAwarded,
      streak: player.dailyStreak,
      totalCoins: player.coins,
      totalDiamonds: player.diamonds,
    });
  } catch (e) {
    console.error('Daily reward error:', e);
    res.status(500).json({ message: 'Server error' });
  }
});

app.post('/api/players/spin', async (req, res) => {
  const authHeader = req.headers['authorization'];
  if (!authHeader?.startsWith('Bearer ')) return res.status(401).json({ message: 'Token required' });
  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const player = await Player.findOne({ userId: decoded.userId });
    if (!player) return res.status(404).json({ message: 'Player not found' });

    const rewards = [50, 100, 50, 200, 100, 300, 50, 150, 500, 100, 300, 50, 200, 50, 100, 50];
    const now = new Date();
    const cooldownMs = 24 * 60 * 60 * 1000;
    const cutoff = new Date(now.getTime() - cooldownMs);
    if (player.lastSpinAt && player.lastSpinAt > cutoff) {
      const nextSpinAt = new Date(player.lastSpinAt.getTime() + cooldownMs);
      return res.status(400).json({
        message: 'Lucky spinner is not ready yet',
        alreadySpun: true,
        nextSpinAt: nextSpinAt.toISOString(),
        remainingSeconds: Math.max(0, Math.ceil((nextSpinAt.getTime() - now.getTime()) / 1000)),
      });
    }

    const prizeIndex = require('crypto').randomInt(rewards.length);
    const rewardCoins = rewards[prizeIndex];
    const spinId = new mongoose.Types.ObjectId().toString();

    await SpinTransaction.create({
      spinId,
      player: player._id,
      userId: player.userId,
      prizeIndex,
      rewardCoins,
      status: 'pending',
    });

    const claimedPlayer = await Player.findOneAndUpdate(
      {
        _id: player._id,
        $or: [{ lastSpinAt: null }, { lastSpinAt: { $lte: cutoff } }],
      },
      {
        $inc: { coins: rewardCoins },
        $set: { lastSpinAt: now, lastSpinId: spinId },
      },
      { new: true }
    );

    if (!claimedPlayer) {
      await SpinTransaction.deleteOne({ spinId, status: 'pending' });
      const latestPlayer = await Player.findById(player._id);
      const nextSpinAt = latestPlayer?.lastSpinAt
        ? new Date(latestPlayer.lastSpinAt.getTime() + cooldownMs)
        : null;
      return res.status(400).json({
        message: 'Lucky spinner is not ready yet',
        alreadySpun: true,
        nextSpinAt: nextSpinAt ? nextSpinAt.toISOString() : null,
      });
    }

    await SpinTransaction.updateOne(
      { spinId, status: 'pending' },
      { $set: { status: 'claimed', claimedAt: now } }
    );

    res.json({
      success: true,
      spinId,
      prize: { type: 'coins', amount: rewardCoins },
      prizeIndex,
      coins: claimedPlayer.coins,
      diamonds: claimedPlayer.diamonds,
      nextSpinAt: new Date(now.getTime() + cooldownMs).toISOString(),
    });
  } catch (e) {
    console.error('Lucky spinner error:', e);
    res.status(500).json({ message: 'Server error' });
  }
});

app.get('/api/players/spin/status', async (req, res) => {
  const authHeader = req.headers['authorization'];
  if (!authHeader?.startsWith('Bearer ')) return res.status(401).json({ message: 'Token required' });
  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const player = await Player.findOne({ userId: decoded.userId });
    if (!player) return res.status(404).json({ message: 'Player not found' });
    const now = new Date();
    const nextSpinAt = player.lastSpinAt
      ? new Date(player.lastSpinAt.getTime() + 24 * 60 * 60 * 1000)
      : null;
    res.json({
      ready: !nextSpinAt || now >= nextSpinAt,
      nextSpinAt: nextSpinAt ? nextSpinAt.toISOString() : null,
      remainingSeconds: nextSpinAt
        ? Math.max(0, Math.ceil((nextSpinAt.getTime() - now.getTime()) / 1000))
        : 0,
    });
  } catch (e) {
    res.status(500).json({ message: 'Server error' });
  }
});

app.get('/api/players/spin/history', async (req, res) => {
  const authHeader = req.headers['authorization'];
  if (!authHeader?.startsWith('Bearer ')) return res.status(401).json({ message: 'Token required' });
  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const player = await Player.findOne({ userId: decoded.userId });
    if (!player) return res.status(404).json({ message: 'Player not found' });
    const history = await SpinTransaction.find({ player: player._id, status: 'claimed' })
      .sort({ claimedAt: -1 })
      .limit(20)
      .lean();
    res.json({
      history: history.map((item) => ({
        spinId: item.spinId,
        prizeIndex: item.prizeIndex,
        rewardCoins: item.rewardCoins,
        claimedAt: item.claimedAt,
      })),
    });
  } catch (e) {
    res.status(500).json({ message: 'Server error' });
  }
});

// ── PATCH /api/players/reward ─────────────────────────────────────────────────
app.patch('/api/players/reward', async (req, res) => {
  const authHeader = req.headers['authorization'];
  if (!authHeader?.startsWith('Bearer ')) return res.status(401).json({ message: 'Token required' });
  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const { isWinner, scoreGained } = req.body;
    const player = await Player.findOne({ userId: decoded.userId });
    if (!player) return res.status(404).json({ message: 'Player not found' });

    normalizePlayerXP(player);
    const coinsGained = isWinner ? 50 : 0;
    const xpGained = isWinner ? 30 : 0;

    if (isWinner) player.wins += 1;
    else player.losses += 1;

    player.coins += coinsGained;
    player.gamesPlayed += 1;
    player.totalScore = (player.totalScore || 0) + (scoreGained || 0);
    player.averageScore = player.gamesPlayed > 0
        ? (player.wins / (player.wins + player.losses)) * 100
        : 0;

    const xpResult = applyMatchXP(player.xp, player.level, isWinner);
    player.level = xpResult.level;
    player.xp = xpResult.currentXP;

    await player.save();
    res.json({
      success: true,
      coinsGained,
      xpGained,
      newLevel: player.level,
      newXp: player.xp,
      targetXP: xpResult.targetXP,
      newCoins: player.coins,
    });
  } catch (e) {
    console.error('Reward error:', e);
    res.status(500).json({ message: 'Server error' });
  }
});

app.get("/", (req, res) => res.send("Backend is running!"));

function getUserIdFromRequest(req) {
  const authHeader = req.headers['authorization'];
  if (!authHeader?.startsWith('Bearer ')) return null;
  try {
    return jwt.verify(authHeader.split(' ')[1], JWT_SECRET).userId;
  } catch (_) {
    return null;
  }
}

app.get("/api/players/missions", async (req, res) => {
  const userId = getUserIdFromRequest(req);
  if (!userId) return res.status(401).json({ message: 'Token required' });
  const player = await Player.findOne({ userId });
  if (!player) return res.status(404).json({ message: 'Player not found' });
  const todayKey = new Date().toISOString().slice(0, 10);
  if (player.missionDate !== todayKey) {
    player.missionDate = todayKey;
    player.missions = {
      matchesPlayed: 0,
      boxesMade: 0,
      matchesWon: 0,
      claimed: { matchesPlayed: false, boxesMade: false, matchesWon: false },
    };
    await player.save();
  }
  res.json({ date: todayKey, missions: player.missions });
});

app.post("/api/players/missions/claim", async (req, res) => {
  const userId = getUserIdFromRequest(req);
  if (!userId) return res.status(401).json({ message: 'Token required' });
  const { missionId } = req.body || {};
  const targets = { matchesPlayed: 3, boxesMade: 10, matchesWon: 2 };
  const rewards = { matchesPlayed: 100, boxesMade: 120, matchesWon: 150 };
  if (!targets[missionId]) return res.status(400).json({ message: 'Invalid mission' });
  const player = await Player.findOne({ userId });
  if (!player) return res.status(404).json({ message: 'Player not found' });
  const todayKey = new Date().toISOString().slice(0, 10);
  if (player.missionDate !== todayKey) {
    return res.status(400).json({ message: 'Mission progress has reset' });
  }
  if (player.missions.claimed[missionId]) {
    return res.status(400).json({ message: 'Already claimed', alreadyClaimed: true });
  }
  if ((player.missions[missionId] || 0) < targets[missionId]) {
    return res.status(400).json({ message: 'Mission not complete' });
  }
  player.missions.claimed[missionId] = true;
  player.coins = (player.coins || 0) + rewards[missionId];
  await player.save();
  res.json({ success: true, reward: rewards[missionId], coins: player.coins, missions: player.missions });
});

app.get("/api/players/leaderboard/weekly", async (req, res) => {
  const userId = getUserIdFromRequest(req);
  if (!userId) return res.status(401).json({ message: 'Token required' });
  const weekKey = getWeekStartKey();
  await ensureWeeklyReset(weekKey);
  const players = await Player.find({})
    .sort({ weeklyWins: -1, wins: -1, level: -1, username: 1 })
    .select('username profileImage weeklyWins wins level');
  const current = await Player.findOne({ userId });
  const rank = current
    ? players.findIndex((p) => p.username === current.username) + 1
    : null;
  res.json({ weekStart: weekKey, rank: rank && rank > 0 ? rank : null, players });
});

app.post("/api/players/block", async (req, res) => {
  const userId = getUserIdFromRequest(req);
  if (!userId) return res.status(401).json({ message: 'Token required' });
  const { playerId } = req.body || {};
  const player = await Player.findOne({ userId });
  const target = await findPlayerDoc(playerId);
  if (!player || !target) return res.status(404).json({ message: 'Player not found' });
  if (!player.blockedPlayers.some((id) => id.toString() === target._id.toString())) {
    player.blockedPlayers.push(target._id);
    await player.save();
  }
  res.json({ success: true });
});

app.post("/api/players/unblock", async (req, res) => {
  const userId = getUserIdFromRequest(req);
  if (!userId) return res.status(401).json({ message: 'Token required' });
  const { playerId } = req.body || {};
  const player = await Player.findOne({ userId });
  const target = await findPlayerDoc(playerId);
  if (!player || !target) return res.status(404).json({ message: 'Player not found' });
  player.blockedPlayers = player.blockedPlayers.filter((id) => id.toString() !== target._id.toString());
  await player.save();
  res.json({ success: true });
});

app.get("/api/players/blocked", async (req, res) => {
  const userId = getUserIdFromRequest(req);
  if (!userId) return res.status(401).json({ message: 'Token required' });
  const player = await Player.findOne({ userId }).populate('blockedPlayers', 'username profileImage');
  if (!player) return res.status(404).json({ message: 'Player not found' });
  res.json({ blockedPlayers: player.blockedPlayers });
});

app.post("/api/players/report", async (req, res) => {
  const userId = getUserIdFromRequest(req);
  if (!userId) return res.status(401).json({ message: 'Token required' });
  const { playerId, reason } = req.body || {};
  const player = await Player.findOne({ userId });
  const target = await findPlayerDoc(playerId);
  if (!player || !target) return res.status(404).json({ message: 'Player not found' });
  player.reports.push({ reportedPlayerId: target._id, reason: String(reason || '').slice(0, 240) });
  await player.save();
  res.json({ success: true });
});

app.post("/api/players/shop/purchase", async (req, res) => {
  const userId = getUserIdFromRequest(req);
  if (!userId) return res.status(401).json({ message: 'Token required' });
  const { itemId, price } = req.body || {};
  const cost = Number(price);
  if (!itemId || !Number.isFinite(cost) || cost < 0) {
    return res.status(400).json({ message: 'Invalid purchase' });
  }
  const player = await Player.findOne({ userId });
  if (!player) return res.status(404).json({ message: 'Player not found' });
  if (player.ownedCosmetics?.includes(itemId)) {
    return res.json({ success: true, coins: player.coins, owned: true });
  }
  if ((player.coins || 0) < cost) {
    return res.status(400).json({ message: 'Not enough coins' });
  }
  player.coins -= cost;
  player.ownedCosmetics ||= [];
  player.ownedCosmetics.push(itemId);
  await player.save();
  res.json({ success: true, coins: player.coins, owned: true });
});

app.patch("/api/players/chat-settings", async (req, res) => {
  const userId = getUserIdFromRequest(req);
  if (!userId) return res.status(401).json({ message: 'Token required' });
  const player = await Player.findOne({ userId });
  if (!player) return res.status(404).json({ message: 'Player not found' });
  player.allowFreeText = req.body?.allowFreeText === true;
  await player.save();
  res.json({ success: true, allowFreeText: player.allowFreeText });
});

app.get("/profile", async (req, res) => {
  const authHeader = req.headers["authorization"];

  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return res.status(401).json({ message: "Token required" });
  }

  const token = authHeader.split(" ")[1];

  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const userId = decoded.userId;

    // ✅ Player data fetch karo userId se
    const player = await Player.findOne({ userId });

    if (!player) {
      return res.status(404).json({ message: "Player not found" });
    }

    normalizePlayerXP(player);
    await player.save();

    res.status(200).json(player);
  } catch (err) {
    console.error("Profile error:", err);
    return res.status(401).json({ message: "Invalid token" });
  }
});

server.on("error", (err) => {
  if (err.code === "EADDRINUSE") {
    console.error(`Port ${PORT} is already in use. Stop the existing server process before starting a new one.`);
    process.exit(1);
  }
  console.error("Server error:", err);
  process.exit(1);
});

server.listen(PORT, "0.0.0.0", () => {
  console.log(`Server running on http://${SERVER_IP}:${PORT}`);
  console.log(`Frontend origin: ${frontendOrigin}`);
});
