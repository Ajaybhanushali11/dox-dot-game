import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../component/audio_helper.dart';
import '../provider/player_provider.dart' show PlayerProvider;
import '../service/auth/auth_service.dart';
import '../service/auth/auth_toggle_screen.dart';

class UserProfileScreen extends StatefulWidget {
  // final Player player;

  const UserProfileScreen({
    super.key, // required Player player,
    //required CircleAvatar child,
    // required this.player, required username, required int level, required diamonds, required wins, required int coins, required int losses, required double averageScore, required int xp,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  File? profileImage;
  final AuthService authService = AuthService();

  late TextEditingController _nameController;
  late String currentUsername;
  // final player =
  //   Provider.of<PlayerProvider>(context, listen: false).currentPlayer;

  @override
  void initState() {
    super.initState();

    final player =
        Provider.of<PlayerProvider>(context, listen: false).currentPlayer;
    currentUsername = player!.username;
    _nameController = TextEditingController(text: currentUsername);
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => profileImage = File(picked.path));
    }
  }

  void _showEditDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Edit Name"),
        content: TextField(
          controller: _nameController,
          decoration: const InputDecoration(hintText: "Enter new name"),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              setState(() => currentUsername = _nameController.text);
              Navigator.pop(context);

              // 👇 return updated name and image path to Header
              Navigator.pop(context, {
                'username': currentUsername,
                'profileImage': profileImage?.path ?? ''
              });
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Widget _buildXPBar(int xp, int leval) {
    double xpPercentage = (xp % 100) / 100;
    return Column(
      children: [
        Text("Level $leval", style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LinearProgressIndicator(
            value: xpPercentage,
            backgroundColor: Colors.white24,
            color: Colors.amber,
            minHeight: 8,
          ),
        ),
        Text("${xp % 100} / 100 XP",
            style: const TextStyle(fontSize: 12, color: Colors.white54)),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Container(
      width: 90,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(title,
              style: const TextStyle(fontSize: 14, color: Colors.white70)),
          const SizedBox(height: 5),
          Text(value,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  void handleLogout(BuildContext context) async {
    //AudioHelper.playLineTapSound(true);
    await authService.logout(); // Token ko remove karenge
    // Navigator ko use karke AuthToggleScreen pe redirect karenge
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AuthToggleScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player =
        Provider.of<PlayerProvider>(context, listen: false).currentPlayer;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Profile",
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: _showEditDialog),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              AudioHelper.playLineTapSound(true);
              handleLogout(context);
              // TODO: handle logout
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade900, Colors.blue.shade500],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).size.height * 0.15,
            left: 20,
            right: 20,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.white,
                            child: CircleAvatar(
                              radius: 47,
                              backgroundImage: profileImage != null
                                  ? FileImage(profileImage!)
                                  : const AssetImage(
                                          'assets/images/default_avatar.png')
                                      as ImageProvider,
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: _pickImage,
                              child: const CircleAvatar(
                                radius: 15,
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.edit,
                                    color: Colors.white, size: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(currentUsername,
                          style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      const SizedBox(height: 10),
                      _buildXPBar(player!.level, player.xp),
                      const SizedBox(height: 25),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildStatCard(
                              "Wins", player.wins.toString(), Colors.green),
                          _buildStatCard(
                              "Losses", player.losses.toString(), Colors.red),
                          _buildStatCard(
                              "Avg",
                              player.averageScore.toStringAsFixed(1),
                              Colors.orange),
                        ],
                      ),
                      const SizedBox(height: 25),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildStatCard(
                              "Coins", player.coins.toString(), Colors.amber),
                          _buildStatCard("Diamonds", player.diamonds.toString(),
                              Colors.cyanAccent),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
