require('dotenv').config();

const express = require('express');
const mongoose = require('mongoose');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const http = require('http');
const { Server } = require('socket.io');
const bodyParser = require('body-parser');
const cors = require('cors');
//const { OAuth2Client } = require('google-auth-library');


const gameRoutes = require('./routes/gameRoutes');
const playerRoutes = require('./routes/playerRoutes');
const User = require('./models/user');
const Game = require('./models/game');
const Player = require('./models/Player');

const app = express();
const server = http.createServer(app);

app.use(express.json());
app.use(bodyParser.json());
app.use(cors());

const io = new Server(server, {
  cors: {
    origin: "*",
  },
});

let rooms = {};

io.on("connection", (socket) => {
  console.log("New client connected:", socket.id);

  socket.on("create_room", (roomId) => {
    rooms[roomId] = [socket.id];
    socket.join(roomId);
    console.log("Room created:", roomId);
  });
  socket.on("join_room", (roomId) => {
  if (!rooms[roomId]) {
    // Room doesn't exist, create it and join
    rooms[roomId] = [socket.id];
    socket.join(roomId);
    console.log("Room created:", roomId);

    // ✅ TEMP: Start game for testing with 1 player
    io.to(roomId).emit("start_game", "Single player testing mode");
  } else if (rooms[roomId].length === 1) {
    // Second player joins
    rooms[roomId].push(socket.id);
    socket.join(roomId);
    io.to(roomId).emit("start_game", "Both players connected");
  } else {
    // Room full
    socket.emit("error", "Room full or not found");
  }
});

  //ye code jab 2 player join krenge tab bhi ye hoga play
/*
  socket.on("join_room", (roomId) => {
    if (rooms[roomId] && rooms[roomId].length === 1) {
      rooms[roomId].push(socket.id);
      socket.join(roomId);
      io.to(roomId).emit("start_game", "Both players connected");
    } else {
      socket.emit("error", "Room full or not found");
    }
  });*/

  socket.on("make_move", ({ roomId, move }) => {
    socket.to(roomId).emit("receive_move", move);
  });
socket.on("game_over", async ({ roomId, winnerId, loserId, winnerScore, loserScore }) => {
  console.log("Game Over:", roomId);

  try {
    // Winner update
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

    // Loser update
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
    console.error("Error updating player stats:", error);
  }
});

  socket.on("disconnect", () => {
    console.log("Client disconnected:", socket.id);
    for (const room in rooms) {
      rooms[room] = rooms[room].filter((id) => id !== socket.id);
      if (rooms[room].length === 0) delete rooms[room];
    }
  });
});





//const client = new OAuth2Client(process.env.GOOGLE_CLIENT_ID);
/*
// ✅ CORS Enable Karo (Local Network ke liye)
app.use(cors({
  origin: ['http://192.168.0.102:3000'], // ✅ Yaha IP dalna zaroori hai
  credentials: true
}));
*/
mongoose.connect('mongodb://localhost:27017/box_dot_game')
  .then(() => console.log('MongoDB connected!'))
  .catch((err) => console.error('MongoDB connection error:', err));


const JWT_SECRET = process.env.JWT_SECRET;
console.log("JWT_SECRET:", JWT_SECRET);



app.post('/verifyToken', (req, res) => {
  const authHeader= req.headers['authorization'];

  if (!authHeader ||!authHeader.startsWith('Bearer ')) {
    console.log("Token missing in request");
    return res.status(401).json({ valid: false, message: 'Token required' });
  }
  const token = authHeader.split(' ')[1];


  jwt.verify(token, JWT_SECRET, (err, decoded) => {
    if (err) {
      console.log('Token verification failed:', err.message);
      return res.status(401).json({ valid: false, message: 'Invalid token' });
    }
     // Yaha decode karke payload dekho
     const decodedToken = jwt.decode(token);
     console.log("Decoded Token:", decodedToken);
 
     console.log('Token verified successfully:', decoded);
     res.status(200).json({ valid: true, message: 'Token valid', userId:decoded.userId});
  });
});


app.post('/login', async (req, res) => {
  console.log("Login API hit");
  const { email, password } = req.body;

  try {
    const user = await User.findOne({ email });

    if (!user) {
      console.log("User not found for email:", email);
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      console.log("Invalid password for email:", email);
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    const token = jwt.sign({ userId: user._id }, JWT_SECRET, { expiresIn: '1d' });

    console.log("Generated Token:", token);
    res.status(200).json({ 
      message: 'Login successful',
       token: token,
       player:{
    username: user.username,
    coins: user.coins,
    diamonds: user.diamonds,
    level: user.level,
    wins: user.wins,
    losses: user.losses,
    xp: user.xp,
    averageScore: user.averageScore
      } });

  } catch (error) {
    console.error("Login error:", error);
    res.status(500).json({ message: 'Server error', error: error.message });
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
app.post('/register', async (req, res) => {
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
      return res.status(409).json({ message: 'Email already registered' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const newUser = new User({ email, password: hashedPassword, });

   await newUser.save();
   // console.log("New player created:", newPlayer);

    
    // ✅ Create Player stats along with User
    const newPlayer = new Player({
      userId: newUser._id, // Link player with user
      username: email.split('@')[0],
      wins: 0,
      losses: 0,
      averageScore: 0,
      coins: 0,
      diamonds: 0,
      level: 1,
      xp: 0,
      totalScore: 0,
      gamesPlayed: 0
    });
    await newPlayer.save();

    console.log("New user registered:", newUser);
    console.log("New player created:", newPlayer);

    const token = jwt.sign({ userId: newUser._id }, JWT_SECRET, { expiresIn: '1d' });

    res.status(201).json({ success: true, message: 'User registered successfully', token: token ,player: newPlayer});

  } catch (error) {
    console.error("Registration error:", error);

    //  MongoDB duplicate key error
    if (error.code === 11000) {
      return res.status(409).json({ message: 'Email already registered' });
    }
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});


app.use('/api/games', gameRoutes);
app.use('/api/players', playerRoutes);
app.get('/', (req, res) => res.send('Backend is running!'));

io.on('connection', (socket) => {
  console.log('New player connected:', socket.id);
  socket.on('disconnect', () => {
    console.log('Player disconnected:', socket.id);
  });
});

app.get('/profile', async (req, res) => {
  const authHeader = req.headers['authorization'];

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'Token required' });
  }

  const token = authHeader.split(' ')[1];

  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const userId = decoded.userId;

    // ✅ Player data fetch karo userId se
    const player = await Player.findOne({ userId });

    if (!player) {
      return res.status(404).json({ message: 'Player not found' });
    }

    res.status(200).json(player);
  } catch (err) {
    console.error('Profile error:', err);
    return res.status(401).json({ message: 'Invalid token' });
  }
});


const PORT = 3000;
server.listen(PORT,() => {
  console.log(`Server running on http://192.168.0.102:${PORT}`);
});