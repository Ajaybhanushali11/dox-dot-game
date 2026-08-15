require("dotenv").config();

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

const app = express();
const server = http.createServer(app);

const frontendOrigin = `http://${process.env.FRONTEND_IP || "localhost"}:${process.env.FRONTEND_PORT || "3000"}`;

const allowedOrigins = [
  frontendOrigin,
];

// Add wildcard localhost and LAN IPs for development
if (process.env.NODE_ENV !== "production") {
  allowedOrigins.push(/^http:\/\/localhost:\d+$/);
  allowedOrigins.push(/^http:\/\/127\.0\.0\.1:\d+$/);
  allowedOrigins.push(/^http:\/\/192\.168\.\d+\.\d+(:\d+)?$/);
  allowedOrigins.push(/^http:\/\/10\.0\.2\.2(:\d+)?$/);
}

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

    const player = await Player.findOne({ userId: user._id });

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
    const { username } = req.body;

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
      lines: [],
      scores: { [hostIdStr]: 0 },
      completedBoxes: [],
      createdAt: Date.now(),
    };
    socket.join(roomId);
    console.log(`🏠 Private room created: ${roomId} by user ${hostIdStr} (Socket ID: ${socket.id})`);
    socket.emit("room_created", { roomId, entryFee });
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
      const [hostId, guestId] = room.players;
      room.currentPlayer = hostId;
      room.scores = { [hostId]: 0, [guestId]: 0 };

      const hostPayload = await getPlayerPayload(hostId);
      const guestPayload = await getPlayerPayload(guestId);

      const hostSocketId = room.socketIds[0];
      const guestSocketId = room.socketIds[1] || socket.id;

      const hostStartPayload = {
        roomId,
        opponent: guestPayload,
        youStart: true,
      };

      const guestStartPayload = {
        roomId,
        opponent: hostPayload,
        youStart: false,
      };

      // Emit to direct socket connections
      if (hostSocketId) io.to(hostSocketId).emit("start_game", hostStartPayload);
      if (guestSocketId) io.to(guestSocketId).emit("start_game", guestStartPayload);

      // Also emit via user presence mapping in case sockets reconnected
      emitToUser(hostId, "start_game", hostStartPayload);
      emitToUser(guestId, "start_game", guestStartPayload);

      io.to(roomId).emit("turn_update", {
        currentPlayer: hostId,
      });

      console.log(`🎮 MATCH STARTED in room ${roomId}: ${hostId} vs ${guestId}`);
    }
  });

  socket.on("leave_room", (data) => {
    const roomId = typeof data === "object" && data !== null ? data.roomId : data;
    if (roomId && rooms[roomId]) {
      console.log(`🚪 Player left room ${roomId}, cleaning up.`);
      socket.leave(roomId);
      delete rooms[roomId];
    }
  });

  // 💡 COMPLETE WORKING MATCHMAKING SYSTEM
  socket.on("join_match", async (data) => {
    console.log("=== JOIN MATCH RECEIVED ===");
    console.log("Data:", data);

    const localUserId = data?.userId;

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
      if (waiting.length > 0 && waiting[0].userData.userId !== localUserId) {
        const peerSocket = waiting.shift();
        const peerUserId = peerSocket.userData.userId;
        const peerUsername = peerSocket.userData.username;

        const peerPlayerProfile = await Player.findOne({ userId: peerUserId });

        // Create unique room
        const roomId = `room-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`;
        
        // Create room with proper structure
        rooms[roomId] = {
          players: [peerUserId, localUserId],
          currentPlayer: peerUserId, // First player (who waited) starts
          lines: [],
          scores: { [peerUserId]: 0, [localUserId]: 0 },
          completedBoxes: [],
          createdAt: Date.now(),
          isFinished: false,
          cleanupTimer: null,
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
          youStart: true
        };
        const startPayloadLocal = {
          roomId,
          opponent: peerPayload,
          youStart: false
        };

        socket.emit("start_game", startPayloadLocal);
        peerSocket.emit("start_game", startPayloadPeer);

        emitToUser(peerUserId, "start_game", startPayloadPeer);
        emitToUser(localUserId, "start_game", startPayloadLocal);

        // Broadcast initial turn
        io.to(roomId).emit("turn_update", {
          currentPlayer: peerUserId
        });
        emitToUser(peerUserId, "turn_update", { currentPlayer: peerUserId });
        emitToUser(localUserId, "turn_update", { currentPlayer: peerUserId });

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
      from: {
        x: Math.round(move.from.x / SPACING) * SPACING,
        y: Math.round(move.from.y / SPACING) * SPACING
      },
      to: {
        x: Math.round(move.to.x / SPACING) * SPACING,
        y: Math.round(move.to.y / SPACING) * SPACING
      },
      playerId: move.playerId
    };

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
      });
      console.log("🔄 Turn changed to:", nextPlayerId);
    } else {
      console.log("🎉 Player gets another turn");
    }

    console.log("✅ Move processed successfully\n");
  });

  socket.on("timeout_occurred", ({ roomId, playerId }) => {
    console.log(`⏱️ TIMEOUT OCCURRED in Room: ${roomId}, Player: ${playerId}`);
    const room = rooms[roomId];
    if (!room) {
      console.log(`❌ Room not found: ${roomId}`);
      return;
    }

    // Validate that it's actually this player's turn
    if (room.currentPlayer !== playerId) {
      console.log(`❌ Timeout rejected. Current player is ${room.currentPlayer}, not ${playerId}`);
      return;
    }

    // Switch turn to the other player
    const nextPlayerId = room.players.find(id => id !== playerId);
    room.currentPlayer = nextPlayerId;

    // Broadcast player_timeout to the room
    io.to(roomId).emit("player_timeout", {
      timedOutPlayerId: playerId,
      nextPlayerId: nextPlayerId
    });
    console.log(`🔄 Turn changed due to timeout to: ${nextPlayerId}`);
  });

  socket.on("rejoin_room", ({ roomId, playerId }) => {
    console.log(`🔄 Rejoin room request for ${roomId} by player ${playerId}`);
    const room = rooms[roomId];
    if (!room) {
      console.log(`❌ Rejoin failed: Room ${roomId} not found`);
      return socket.emit("error", "Room not found or game finished");
    }
    if (room.cleanupTimer) {
      clearTimeout(room.cleanupTimer);
      room.cleanupTimer = null;
      console.log(`⏱️ Cancelled cleanup timer for room ${roomId}`);
    }
    socket.join(roomId);
    socket.emit("game_state_sync", {
      roomId,
      lines: room.lines || [],
      scores: room.scores || {},
      completedBoxes: room.completedBoxes || [],
      currentPlayer: room.currentPlayer,
      players: room.players,
    });
    socket.to(roomId).emit("opponent_reconnected", { playerId });
    console.log(`✅ Game state synced to rejoining player ${playerId}`);
  });

  socket.on("send_chat", ({ roomId, playerId, message, isPrivate }) => {
    const room = rooms[roomId];
    if (!room || room.isFinished) {
      console.log(`🚫 Chat blocked: Room ${roomId} does not exist or game is finished.`);
      return;
    }
    const messageId = `${Date.now()}-${Math.random().toString(36).substr(2, 9)}`;
    const timestamp = new Date().toISOString();
    console.log(`💬 CHAT in Room: ${roomId}, Player: ${playerId}, Message: ${message}, Private: ${!!isPrivate}, MsgID: ${messageId}`);
    // Broadcast to everyone in the room
    io.to(roomId).emit("chat_message", { messageId, playerId, message, isPrivate, timestamp });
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

  socket.on('rematch_accepted', ({ roomId, fromPlayerId }) => {
    console.log(`✅ Rematch accepted in room: ${roomId}`);
    const room = rooms[roomId];
    if (room) {
      room.isFinished = false;
      // Reset room state for a fresh game
      room.lines = [];
      room.completedBoxes = [];
      const [p1, p2] = room.players;
      room.scores = { [p1]: 0, [p2]: 0 };
      // Swap who starts (loser starts rematch)
      room.currentPlayer = fromPlayerId;
      io.to(roomId).emit('rematch_start', {
        roomId,
        firstPlayer: fromPlayerId,
      });
      io.to(roomId).emit('turn_update', { currentPlayer: fromPlayerId });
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

    // Register host room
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

    const invitePayload = {
      fromUserId: fromUserId.toString(),
      fromUsername: fromUsername || 'Buddy',
      fromAvatar: fromAvatar || '',
      roomCode,
      entryFee: entryFee || 100,
      timestamp: Date.now(),
    };

    // Emit to target user's presence sockets
    emitToUser(toUserId.toString(), 'game_invite_received', invitePayload);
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
    if (!room) {
      return socket.emit('error', 'Game invite expired or room no longer exists.');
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

      io.to(hostSocketId).emit('start_game', {
        roomId: roomCode,
        opponent: guestPayload,
        youStart: true,
      });

      io.to(guestSocketId).emit('start_game', {
        roomId: roomCode,
        opponent: hostPayload,
        youStart: false,
      });

      io.to(roomCode).emit('turn_update', {
        currentPlayer: hostId,
      });

      console.log(`🎮 MATCH STARTED via Invite: ${hostId} vs ${guestId} in ${roomCode}`);
    }
  });

  socket.on('decline_game_invite', (data) => {
    const { roomCode, fromUserId, reason } = data || {};
    console.log(`❌ Game invite DECLINED for room ${roomCode} from ${fromUserId}`);
    if (fromUserId) {
      emitToUser(fromUserId.toString(), 'game_invite_declined', {
        roomCode,
        reason: reason || 'Invite was declined.',
      });
    }
    if (roomCode && rooms[roomCode]) {
      delete rooms[roomCode];
    }
  });

  socket.on('cancel_game_invite', (data) => {
    const { roomCode, toUserId } = data || {};
    console.log(`🚫 Game invite CANCELLED for room ${roomCode} to ${toUserId}`);
    if (toUserId) {
      emitToUser(toUserId.toString(), 'game_invite_cancelled', { roomCode });
    }
    if (roomCode && rooms[roomCode]) {
      delete rooms[roomCode];
    }
  });

  socket.on(
    "game_over",
    async ({ roomId, winnerId, loserId, winnerScore, loserScore }) => {
      const room = rooms[roomId];
      if (room) {
        room.isFinished = true;
      }
      try {
        // Update winner stats
        const winner = await Player.findOne({ userId: winnerId });
        if (winner) {
          winner.wins += 1;
          winner.coins += 10;
          winner.xp += 20;
          winner.totalScore += winnerScore;
          winner.gamesPlayed += 1;
          winner.averageScore = winner.totalScore / winner.gamesPlayed;
          if (winner.xp >= 100) {
            winner.level += 1;
            winner.xp -= 100;
          }
          await winner.save();
        }

        // Update loser stats
        const loser = await Player.findOne({ userId: loserId });
        if (loser) {
          loser.losses += 1;
          loser.xp += 5;
          loser.totalScore += loserScore;
          loser.gamesPlayed += 1;
          loser.averageScore = loser.totalScore / loser.gamesPlayed;
          if (loser.xp >= 100) {
            loser.level += 1;
            loser.xp -= 100;
          }
          await loser.save();
        }

        io.to(roomId).emit("game_stats_updated", { success: true });
      } catch (error) {
        console.error("Error updating stats:", error);
      }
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

      // Update player stats server-side
      try {
        if (winnerId) {
          const winner = await Player.findOne({ userId: winnerId });
          if (winner) {
            winner.wins += 1;
            winner.coins += 10;
            winner.xp += 20;
            winner.gamesPlayed += 1;
            if (winner.xp >= 100) {
              winner.level += 1;
              winner.xp -= 100;
            }
            await winner.save();
          }
        }
        if (loserId) {
          const loser = await Player.findOne({ userId: loserId });
          if (loser) {
            loser.losses += 1;
            loser.xp += 5;
            loser.gamesPlayed += 1;
            if (loser.xp >= 100) {
              loser.level += 1;
              loser.xp -= 100;
            }
            await loser.save();
          }
        }
      } catch (err) {
        console.error("Error updating stats for forfeit:", err);
      }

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

    // Remove from waiting list
    const waitingIndex = waiting.findIndex((client) => client.id === socket.id);
    if (waitingIndex !== -1) {
      waiting.splice(waitingIndex, 1);
    }

    // Clean up rooms
    for (const roomId in rooms) {
      const room = rooms[roomId];
      if (room && room.players) {
        if (userId && room.players.includes(userId)) {
          console.log(`🔌 Player ${userId} in Room ${roomId} disconnected.`);
          io.to(roomId).emit("opponent_disconnected", { playerId: userId });

          if (room.isFinished) {
            console.log(`🧹 Room ${roomId} is finished. Deleting.`);
            if (room.cleanupTimer) clearTimeout(room.cleanupTimer);
            delete rooms[roomId];
          } else if (!room.cleanupTimer) {
            console.log(`⏱️ Starting 2-minute grace period before cleaning up room ${roomId}`);
            room.cleanupTimer = setTimeout(() => {
              const activePlayers = room.players.filter(id => isUserConnected(id));
              if (activePlayers.length === 0) {
                console.log(`🧹 Room ${roomId} is empty/abandoned. Deleting.`);
                delete rooms[roomId];
              } else {
                room.cleanupTimer = null;
              }
            }, 120000); // 2 minutes grace period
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
  const boxSize = GRID_SIZE - 1; // 4x4 boxes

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

// ── PATCH /api/players/daily-reward ──────────────────────────────────────────
app.patch('/api/players/daily-reward', async (req, res) => {
  const authHeader = req.headers['authorization'];
  if (!authHeader?.startsWith('Bearer ')) return res.status(401).json({ message: 'Token required' });
  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const player = await Player.findOne({ userId: decoded.userId });
    if (!player) return res.status(404).json({ message: 'Player not found' });

    const now = new Date();
    const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());

    if (player.lastClaimedAt) {
      const lastClaim = new Date(player.lastClaimedAt);
      const lastClaimDay = new Date(lastClaim.getFullYear(), lastClaim.getMonth(), lastClaim.getDate());
      if (lastClaimDay.getTime() === today.getTime()) {
        return res.status(400).json({ message: 'Already claimed today', alreadyClaimed: true });
      }
      // Check if streak should continue or reset
      const diffDays = Math.floor((today - lastClaimDay) / (1000 * 60 * 60 * 24));
      if (diffDays === 1) {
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

    const coinsGained = isWinner ? 50 : 10;
    const xpGained = isWinner ? 25 : 5;

    if (isWinner) player.wins += 1;
    else player.losses += 1;

    player.coins += coinsGained;
    player.xp += xpGained;
    player.gamesPlayed += 1;
    player.totalScore = (player.totalScore || 0) + (scoreGained || 0);
    player.averageScore = player.gamesPlayed > 0 ? player.totalScore / player.gamesPlayed : 0;

    // Level up check
    while (player.xp >= 100) {
      player.level += 1;
      player.xp -= 100;
    }

    await player.save();
    res.json({ success: true, coinsGained, xpGained, newLevel: player.level, newXp: player.xp, newCoins: player.coins });
  } catch (e) {
    console.error('Reward error:', e);
    res.status(500).json({ message: 'Server error' });
  }
});

app.get("/", (req, res) => res.send("Backend is running!"));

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

    res.status(200).json(player);
  } catch (err) {
    console.error("Profile error:", err);
    return res.status(401).json({ message: "Invalid token" });
  }
});

const PORT = process.env.SERVER_PORT || 3000;
const SERVER_IP = process.env.SERVER_IP || "0.0.0.0";
server.listen(PORT, "0.0.0.0", () => {
  console.log(`Server running on http://${SERVER_IP}:${PORT}`);
});
