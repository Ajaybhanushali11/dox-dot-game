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
const Game = require("./models/game");
const Player = require("./models/Player");

const app = express();
const server = http.createServer(app);

app.use(express.json());
app.use(bodyParser.json());
app.use(cors());

const io = new Server(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"],
    credentials: true, // if using cookies
  },
});

let rooms = {};
const waiting = [];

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

// ✅ CORS Enable Karo (Local Network ke liye)
app.use(
  cors({
    origin: ["http://192.168.29.219:3000"], // ✅ Yaha IP dalna zaroori hai
    credentials: true,
  })
);
mongoose
  .connect("mongodb://localhost:27017/box_dot_game")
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
  const { email, password } = req.body;

  try {
    const user = await User.findOne({ email });

    if (!user) {
      console.log("User not found for email:", email);
      return res.status(401).json({ message: "Invalid email or password" });
    }

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      console.log("Invalid password for email:", email);
      return res.status(401).json({ message: "Invalid email or password" });
    }

    const token = jwt.sign({ userId: user._id }, JWT_SECRET, {
      expiresIn: "1d",
    });

    console.log("Generated Token:", token);
    res.status(200).json({
      message: "Login successful",
      token: token,
      player: {
        username: user.username,
        coins: user.coins,
        diamonds: user.diamonds,
        level: user.level,
        wins: user.wins,
        losses: user.losses,
        xp: user.xp,
        averageScore: user.averageScore,
      },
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
    //  Pehle check karo ki email already exist karta hai ya nahi
    const existingUser = await User.findOne({ email });
    if (existingUser) {
      console.log("Email already registered:", email);
      return res.status(409).json({ message: "Email already registered" });
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const newUser = new User({ email, password: hashedPassword });

    await newUser.save();
    // console.log("New player created:", newPlayer);

    // ✅ Create Player stats along with User
    const newPlayer = new Player({
      userId: newUser._id, // Link player with user
      username: email.split("@")[0],
      wins: 0,
      losses: 0,
      averageScore: 0,
      coins: 5000,
      diamonds: 10,
      level: 1,
      xp: 0,
      totalScore: 0,
      gamesPlayed: 0,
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

  // Room creation and joining
  socket.on("create_room", (roomId) => {
    rooms[roomId] = [socket.id];
    socket.join(roomId);
    console.log("Room created:", roomId);
  });

  socket.on("join_room", (roomId) => {
    if (!rooms[roomId]) {
      rooms[roomId] = [socket.id];
      socket.join(roomId);
      console.log("Room created:", roomId);
      io.to(roomId).emit("start_game", "Single player testing mode");
    } else if (rooms[roomId].length === 1) {
      rooms[roomId].push(socket.id);
      socket.join(roomId);
      io.to(roomId).emit("start_game", "Both players connected");
    } else {
      socket.emit("error", "Room full or not found");
    }
  });

  // 💡 IMPORTANT: Made the function 'async' to use 'await' for DB call
  socket.on("join_match", async (data) => {
    console.log("LOG: join_match received."); // <--- New Log here

    const localUserId = data?.userId;

    // --- 1. Fetch Local Player Profile ---
    // If you're allowing guests, you can skip this, but for logged-in users, it's essential
    if (!localUserId) {
      console.log("LOG: ERROR - User ID missing in join_match data.");

      return socket.emit("error", "User ID missing for matchmaking.");
    }

    // 🛑 CRITICAL FIX: Ensure localUserId is converted to MongoDB ObjectId
    // This solves the 'Profile not found' error when the user ID is a string.
    let objectIdUserId;
    try {
      objectIdUserId = new mongoose.Types.ObjectId(localUserId);
    } catch (e) {
      console.error(`LOG: ERROR - Invalid UserId format: ${localUserId}`);
      return socket.emit("error", "Invalid user ID format.");
    } // Fetch profile to get the correct username
    /* // Fetch profile to get the correct username
    const localPlayerProfile = await Player.findOne({ userId: localUserId });
*/
    // ✅ FIX APPLIED: You must use the objectIdUserId variable here!
    const localPlayerProfile = await Player.findOne({ userId: objectIdUserId });

    if (!localPlayerProfile) {
      console.error(`Profile not found for userId: ${localUserId}`);
      return socket.emit("error", "Player profile not found for matchmaking.");
    }

    // Store the fetched data for later use (e.g., if this socket waits)
    socket.userData = {
      userId: localUserId,
      username: localPlayerProfile.username || `P-${localUserId.slice(0, 4)}`,
    };

    console.log(
      `Matchmaking attempt: User ID: ${localUserId}, Username: ${socket.userData.username}`
    );

    // --- 2. Matchmaking Logic ---
    if (waiting.length > 0) {
      const peerSocket = waiting.shift();

      // Peer data is already stored in userData when they started waiting
      const peerUserId = peerSocket.userData.userId;
      const peerUsername = peerSocket.userData.username;

      // 🛑 CRITICAL DUPLICATE ID CHECK
      if (peerUserId === localUserId) {
        console.error(
          `LOG: ERROR - Duplicate ID found! ${localUserId}. Re-queueing self.`
        );
        // Re-queue the player who was waiting, and tell the new player about the error.
        waiting.push(peerSocket);
        return socket.emit(
          "error",
          "Error: You are already in the queue or logged in elsewhere."
        );
      }
      console.log(
        `LOG: MATCH FOUND! Players: ${socket.userData.username} vs ${peerUsername}`
      );

      const roomId = `room-${localUserId}-${peerUserId}`;

      // --- 3. Room Creation (No change here) ---

      createRoom(roomId, localUserId, peerUserId); // Room created here

      socket.join(roomId);
      peerSocket.join(roomId);

      // --- 4. CRITICAL FIX: Send specific 'start_game' event to EACH player ---

      // A. Send Start Game message to the LOCAL player (The second joiner)
      socket.emit("start_game", {
        roomId,
        opponent: {
          id: peerUserId,
          username: peerUsername,
        },
        youStart: false, // Optional: You can add this flag if needed
      });

      // B. Send Start Game message to the PEER player (The one waiting)
      peerSocket.emit("start_game", {
        roomId,
        opponent: {
          id: localUserId,
          username: socket.userData.username,
        },
        youStart: true, // Optional: You can add this flag if needed
      });

      // --- 5. Broadcast the starting turn (No change here) ---
      io.to(roomId).emit("turn_update", {
        currentPlayer: rooms[roomId].currentPlayer,
      });
    } else {
      console.log(
        `LOG: Waiting for opponent. ${
          socket.userData.username
        } (ID: ${localUserId.slice(-4)}) added to queue.`
      );

      // Player is waiting
      waiting.push(socket);
      socket.emit("waiting", { username: socket.userData.username });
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
  socket.on("make_move", ({ roomId, move }) => {
    console.log("\n=== 🎯 MAKE_MOVE EVENT START ===");
    console.log("📦 Received move data:");
    console.log("  RoomId:", roomId);
    console.log("  PlayerId:", move.playerId);
    console.log("  From:", JSON.stringify(move.from));
    console.log("  To:", JSON.stringify(move.to));

    // 🛑 STEP 1: Basic validation
    if (!isValidMove(roomId, move)) {
      console.log("❌ BASIC VALIDATION FAILED");
      console.log("  RoomId valid:", !!roomId);
      console.log("  Move object exists:", !!move);
      console.log("  From exists:", !!move?.from);
      console.log("  To exists:", !!move?.to);
      console.log("  PlayerId exists:", !!move?.playerId);

      return socket.emit("move_error", {
        error: "Move data is incomplete or invalid.",
      });
    }
    console.log("✅ Basic validation passed");

    // 🛑 STEP 2: Room validation
    const room = rooms[roomId];
    if (!room) {
      console.log("❌ ROOM NOT FOUND");
      console.log("  Available rooms:", Object.keys(rooms));
      return socket.emit("move_error", { error: "Room not found" });
    }
    console.log("✅ Room found - Players:", room.players);

    // 🛑 STEP 3: Turn validation
    if (room.currentPlayer !== move.playerId) {
      console.log("❌ WRONG TURN");
      console.log("  Current player should be:", room.currentPlayer);
      console.log("  But moving player is:", move.playerId);
      console.log("  All players in room:", room.players);
      return socket.emit("move_error", { error: "It is not your turn" });
    }
    console.log("✅ Turn validation passed");

    // 🛑 STEP 4: Duplicate line check
    const isDuplicate = isLineDrawn(room.lines, move.from, move.to);
    if (isDuplicate) {
      console.log("❌ DUPLICATE LINE DETECTED");
      console.log("  Attempted line - From:", move.from, "To:", move.to);
      console.log("  Total existing lines:", room.lines.length);

      // Show matching lines for debugging
      room.lines.forEach((line, index) => {
        const isMatch = isLineDrawn([line], move.from, move.to);
        if (isMatch) {
          console.log(`  💥 Matching line ${index}:`, {
            from: line.from,
            to: line.to,
          });
        }
      });

      return socket.emit("move_error", { error: "Line already drawn" });
    }
    console.log("✅ No duplicate lines found");

    // ✅ STEP 5: Add the move to room
    console.log("➕ Adding move to room lines...");
    room.lines.push(move);
    console.log("✅ Move added - Total lines now:", room.lines.length);

    // ✅ STEP 6: Check for box completion
    console.log("🔍 Checking for box completion...");
    const boxCompleted = checkForBoxCompletion(room, move);
    console.log("📦 Box completion result:", boxCompleted);
    console.log("📊 Updated scores:", room.scores);

    // ✅ STEP 7: Broadcast the move to all players
    console.log("📢 Broadcasting move to room:", roomId);
    io.to(roomId).emit("receive_move", {
      move: move,
      playerId: move.playerId,
      boxCompleted: boxCompleted,
      scores: room.scores,
    });
    console.log("✅ Move broadcasted successfully");

    // ✅ STEP 8: Change turn if no box was completed
    if (!boxCompleted) {
      const nextPlayerId = room.players.find((id) => id !== move.playerId);
      room.currentPlayer = nextPlayerId;

      console.log("🔄 Changing turn to:", nextPlayerId);

      io.to(roomId).emit("turn_update", {
        currentPlayer: room.currentPlayer,
      });
      console.log("✅ Turn updated");
    } else {
      console.log("🎉 Box completed! Player gets another turn:", move.playerId);
    }

    console.log("=== ✅ MAKE_MOVE EVENT COMPLETED ===\n");
  });
  socket.on(
    "game_over",
    async ({ roomId, winnerId, loserId, winnerScore, loserScore }) => {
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
    }
  );

  // Disconnection handling
  socket.on("disconnect", () => {
    console.log("Client disconnected:", socket.id);

    // Remove from waiting list
    const waitingIndex = waiting.findIndex((client) => client.id === socket.id);
    if (waitingIndex !== -1) {
      waiting.splice(waitingIndex, 1);
    }

    // Clean up rooms
    for (const roomId in rooms) {
      if (Array.isArray(rooms[roomId])) {
        rooms[roomId] = rooms[roomId].filter((id) => id !== socket.id);
        if (rooms[roomId].length === 0) delete rooms[roomId];
      } else if (rooms[roomId]?.players) {
        rooms[roomId].players = rooms[roomId].players.filter(
          (id) => id !== socket.id
        );
        if (rooms[roomId].players.length === 0) {
          delete rooms[roomId];
        } else {
          io.to(roomId).emit("opponent_disconnected");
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

  // Iterate over every possible ssbox on the grid
  for (let i = 0; i < boxSize; i++) {
    for (let j = 0; j < boxSize; j++) {
      // Define the box's top-left coordinate (e.g., 0, 100, 200...)
      const cornerX = i * SPACING;
      const cornerY = j * SPACING;

      const boxIdentifier = `${cornerX},${cornerY}`;

      if (room.completedBoxes.includes(boxIdentifier)) {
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
        room.completedBoxes.push(boxIdentifier); // Mark as scored
        newBoxCompleted = true;
        console.log(`  🎉 BOX COMPLETED at [${i},${j}] by ${playerId}`);
      }
    }
  }

  return newBoxCompleted;
}

app.use("/api/games", gameRoutes);
app.use("/api/players", playerRoutes);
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

const PORT = 3000;
server.listen(PORT, () => {
  console.log(`Server running on http://192.168.0.106:${PORT}`);
});
