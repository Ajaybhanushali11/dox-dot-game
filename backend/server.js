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

const app = express();
const server = http.createServer(app);
const io = new Server(server);


app.use(express.json());
app.use(bodyParser.json());
app.use(cors());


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

const userSchema = new mongoose.Schema({
 name: { type: String, required: false },
  email: { type: String, required: true ,unique: true },
  password: { type: String, required: true },
 // picture: { type: String, required: true },
//ye change
  password: { 
    type: String, 
    required: function () { return this.authProvider === "local"; } // Required only for local users
  },
  //ye googlwe ka he 
  authProvider: { type: String, default: "local" }, // "google" for Google Sign-In users
});
const User = mongoose.model('User', userSchema);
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
    res.status(200).json({ message: 'Login successful', token: token });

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

    res.status(200).json({ success: true,      message: "Google Sign-In Successful",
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
    // 🟠 Pehle check karo ki email already exist karta hai ya nahi
    const existingUser = await User.findOne({ email });
    if (existingUser) {
      console.log("Email already registered:", email);
      return res.status(409).json({ message: 'Email already registered' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const newUser = new User({ email, password: hashedPassword });

    await newUser.save();
    console.log("New user registered:", newUser);

    const token = jwt.sign({ userId: newUser._id }, JWT_SECRET, { expiresIn: '1d' });

    res.status(201).json({ success: true, message: 'User registered successfully', token: token });

  } catch (error) {
    console.error("Registration error:", error);

    // 🔴 MongoDB duplicate key error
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

const PORT = 3000;
server.listen(PORT,() => {
  console.log(`Server running on http://192.168.0.102:${PORT}`);
});