const mongoose = require('mongoose');

const userSchema = new mongoose.Schema({
  name: { type: String, default: "" },
  email: { type: String, required: true, unique: true },
  password: {
    type: String,
    required: function () {
      return this.authProvider === "local";
    },
  },
  authProvider: { type: String, default: "local" }, // "google", "local"
});

module.exports = mongoose.model('User', userSchema);
