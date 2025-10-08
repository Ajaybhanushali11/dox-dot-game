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
function createRoom(roomId, player1) {
  rooms[roomId] = {
    players: [player1],
    currentPlayer: player1.id,
    lines: [],
    scores: { [player1.id]: 0 },
    createdAt: Date.now(),
  };
}
// Add this at the top of your server.js
function isValidMove(roomId, move) {
  // Basic validation - expand as needed
  return !!roomId && !!move && !!move.from && !!move.to && !!move.playerId;
}

//const client = new OAuth2Client(process.env.GOOGLE_CLIENT_ID);

// ✅ CORS Enable Karo (Local Network ke liye)
app.use(
  cors({
    origin: ["http://192.168.0.102:3000"], // ✅ Yaha IP dalna zaroori hai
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
      coins: 0,
      diamonds: 0,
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

const GRID_SIZE = 5; // Must match Dart's gridSize
const SPACING = 100; // Must match Dart's spacing
const TOLERANCE = 0.001; // For safe float comparison

// Helper: Safely check if a line exists (essential for float accuracy)
function isLineDrawn(roomLines, p1, p2) {
  return roomLines.some((line) => {
    const coordsEqual = (c1, c2) => Math.abs(c1 - c2) < TOLERANCE;

    // Check p1-p2 (Forward)
    const matchForward =
      coordsEqual(line.from.x, p1.x) &&
      coordsEqual(line.from.y, p1.y) &&
      coordsEqual(line.to.x, p2.x) &&
      coordsEqual(line.to.y, p2.y);

    // Check p2-p1 (Reverse)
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
} // new code add 10/8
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

  // server.js (Inside io.on("connection", ...) - REPLACE the existing socket.on("join_match", ...))
  // server.js (Inside io.on("connection", ...) - REPLACE the existing join_match)

  socket.on("join_match", (data) => {
    // ... (ID extraction and room creation logic remains the same) ...
    const localUserId = data?.userId || socket.id;
    socket.userData = { userId: localUserId };

    console.log("Matchmaking attempt: User ID:", localUserId);

    if (waiting.length > 0) {
      const peerSocket = waiting.shift();
      const peerUserId = peerSocket.userData?.userId || peerSocket.id;

      const roomId = `room-${localUserId}-${peerUserId}`;

      rooms[roomId] = {
        players: [localUserId, peerUserId],
        currentPlayer: localUserId, // Player 1 (The Joiner) starts the game
        lines: [],
        scores: { [localUserId]: 0, [peerUserId]: 0 },
        completedBoxes: [],
        createdAt: Date.now(),
      };

      socket.join(roomId);
      peerSocket.join(roomId);

      // 1. Send Start Game message
      io.to(roomId).emit("start_game", {
        roomId,
        opponent: {
          id: peerUserId,
          username:
            peerSocket.userData?.username || `P-${peerUserId.slice(0, 4)}`,
        },
      });

      // 2. ✅ CRITICAL ADDITION: Immediately broadcast the starting turn
      io.to(roomId).emit("turn_update", {
        currentPlayer: rooms[roomId].currentPlayer, // Broadcasts the starting player (localUserId)
      });
    } else {
      socket.userData = { userId: localUserId };
      waiting.push(socket);
      socket.emit("waiting");
    }
  });
  // server.js (Inside io.on("connection", ...) - REPLACE the existing socket.on("make_move", ...))
  //10/8
  socket.on("make_move", ({ roomId, move }) => {
    const room = rooms[roomId]; // Step 1: Validate the player's turn.

    if (!room || room.currentPlayer !== move.playerId) {
      return socket.emit("move_error", { error: "It is not your turn" });
    } // Step 2: Validate the line to prevent duplicates (using robust helper).

    const isDuplicate = isLineDrawn(room.lines, move.from, move.to);
    if (isDuplicate) {
      return socket.emit("move_error", { error: "Line already drawn" });
    } // Step 3: If the move is valid, update the server's state.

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
  }); //10/8
  // Game completion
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
//uper vale code me// server.js (REPLACE the existing checkForBoxCompletion function)

function checkForBoxCompletion(room, move) {
  let newBoxCompleted = false;
  const allLines = room.lines;
  const playerId = move.playerId;

  // We rely on the fact that isLineDrawn uses TOLERANCE.
  if (!room.completedBoxes) {
    room.completedBoxes = [];
  }

  // 💡 Iterate over all drawn lines (current and previous) to check for box closures.
  // This is more robust than iterating over theoretical grid points.
  for (const line of allLines) {
    const start = line.start;
    const end = line.end;

    // Determine the line type (with tolerance)
    const isHorizontal = Math.abs(start.y - end.y) < TOLERANCE;
    const isVertical = Math.abs(start.x - end.x) < TOLERANCE;

    // Ensure we check two potential boxes for every line: one on the left/above, one on the right/below.

    // ===================================
    // 1. Check for Boxes formed by this line
    // ===================================

    if (isHorizontal) {
      // Check Box BELOW the line (Top edge)
      const topLeft = { x: Math.min(start.x, end.x), y: start.y };
      const bottomRight = { x: Math.max(start.x, end.x), y: start.y + SPACING };

      const boxIdentifier = `${topLeft.x},${topLeft.y}`;

      if (!room.completedBoxes.includes(boxIdentifier)) {
        const topRight = { x: bottomRight.x, y: topLeft.y };
        const bottomLeft = { x: topLeft.x, y: bottomRight.y };

        const side2 = isLineDrawn(allLines, topRight, bottomRight); // Right side
        const side3 = isLineDrawn(allLines, bottomRight, bottomLeft); // Bottom side
        const side4 = isLineDrawn(allLines, bottomLeft, topLeft); // Left side

        if (side2 && side3 && side4) {
          room.scores[playerId] = (room.scores[playerId] || 0) + 1;
          room.completedBoxes.push(boxIdentifier);
          newBoxCompleted = true;
        }
      }

      // (Optional: Add logic to check box ABOVE if needed, but often unnecessary complexity)
    }

    if (isVertical) {
      // Check Box TO THE RIGHT of the line (Left edge)
      const topLeft = { x: start.x, y: Math.min(start.y, end.y) };
      const bottomRight = { x: start.x + SPACING, y: Math.max(start.y, end.y) };

      const boxIdentifier = `${topLeft.x},${topLeft.y}`;

      if (!room.completedBoxes.includes(boxIdentifier)) {
        const topRight = { x: bottomRight.x, y: topLeft.y };
        const bottomLeft = { x: topLeft.x, y: bottomRight.y };

        const side1 = isLineDrawn(allLines, topLeft, topRight); // Top side
        const side2 = isLineDrawn(allLines, topRight, bottomRight); // Right side
        const side4 = isLineDrawn(allLines, bottomLeft, topLeft); // Left side (already exists)

        if (side1 && side2 && side4) {
          room.scores[playerId] = (room.scores[playerId] || 0) + 1;
          room.completedBoxes.push(boxIdentifier);
          newBoxCompleted = true;
        }
      }

      // (Optional: Add logic to check box TO THE LEFT if needed)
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
  console.log(`Server running on http://192.168.0.102:${PORT}`);
});
