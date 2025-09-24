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

  // Matchmaking system
  socket.on("join_match", () => {
    console.log("join_match called by:", socket.id);

    if (waiting.length > 0) {
      const peer = waiting.shift();
      const roomId = `room-${socket.id}-${peer.id}`;

      rooms[roomId] = {
        players: [socket.id, peer.id],
        currentPlayer: socket.id,
        lines: [],
        scores: { [socket.id]: 0, [peer.id]: 0 },
        createdAt: Date.now(),
      };

      socket.join(roomId);
      peer.join(roomId);

      io.to(roomId).emit("start_game", {
        roomId,
        opponent: {
          id: peer.id,
          username: `P-${peer.id.slice(0, 4)}`,
        },
      });
    } else {
      waiting.push(socket);
      socket.emit("waiting");
    }
  });

  // Add this new, correct function
  socket.on("make_move", ({ roomId, move }) => {
    const room = rooms[roomId];

    // Step 1: Validate the player's turn.
    if (!room || room.currentPlayer !== move.playerId) {
      return socket.emit("invalid_turn", {
        currentPlayer: room.currentPlayer,
      });
    }

    // Step 2: Validate the line to prevent duplicates.
    const isDuplicate = room.lines.some(
      (line) =>
        (line.from.x === move.from.x &&
          line.from.y === move.from.y &&
          line.to.x === move.to.x &&
          line.to.y === move.to.y) ||
        (line.from.x === move.to.x &&
          line.from.y === move.to.y &&
          line.to.x === move.from.x &&
          line.to.y === move.from.y)
    );
    if (isDuplicate) {
      return socket.emit("move_error", { error: "Line already drawn" });
    }

    // Step 3: If the move is valid, update the server's state.
    room.lines.push(move);
    const boxCompleted = checkForBoxCompletion(room, move);

    // Step 4: Broadcast the move to all players in the room.
    io.to(roomId).emit("receive_move", {
      move: move,
      playerId: move.playerId,
      boxCompleted: boxCompleted,
    });

    // Step 5: If no box was completed, change the turn.
    if (!boxCompleted) {
      room.currentPlayer = room.players.find((id) => id !== move.playerId);
      io.to(roomId).emit("turn_update", {
        currentPlayer: room.currentPlayer,
      });
    }
  });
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

// Helper function to check box completion
function checkForBoxCompletion(room, move) {
  // Implement your box completion logic here
  // Return true if box was completed
  return false;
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
