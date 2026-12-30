import 'dart:io';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../component/audio_helper.dart';
import '../models/player.dart';
import '../provider/player_provider.dart' show PlayerProvider;
import '../service/auth/auth_service.dart';
import '../service/auth/auth_toggle_screen.dart';
import '../widgets/avatar_widget.dart';
import '../service/socket_service.dart';
import '../theme/app_colors.dart';
import '../widgets/arcade_background.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen>
    with SingleTickerProviderStateMixin {
  File? profileImage;
  final AuthService authService = AuthService();

  late TextEditingController _nameController;
  late String currentUsername;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  String _playerCode = '';

  @override
  void initState() {
    super.initState();
    final player =
        Provider.of<PlayerProvider>(context, listen: false).currentPlayer;
    currentUsername = player?.username ?? 'Player';
    _nameController = TextEditingController(text: currentUsername);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeInOut);
    _animController.forward();
    _loadOrCreatePlayerCode();
  }

  Future<void> _loadOrCreatePlayerCode() async {
    final player =
        Provider.of<PlayerProvider>(context, listen: false).currentPlayer;
    final storageKey = 'player_public_code_${player?.id ?? 'guest'}';
    final preferences = await SharedPreferences.getInstance();
    String code = preferences.getString(storageKey) ?? '';
    if (code.isEmpty) {
      final uuid = const Uuid().v4().replaceAll('-', '').toLowerCase();
      code = uuid.substring(0, 24);
      await preferences.setString(storageKey, code);
    }
    code = code.toLowerCase();
    await preferences.setString(storageKey, code);
    if (!mounted) return;
    setState(() => _playerCode = code);
  }

  Future<void> _copyPlayerCode() async {
    if (_playerCode.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _playerCode));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Player ID copied')),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage({ValueChanged<String>? onSelected}) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (!mounted) return;
    if (picked != null) {
      final playerProvider =
          Provider.of<PlayerProvider>(context, listen: false);
      final player = playerProvider.currentPlayer;
      final String selectedProfileImage;
      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        final mimeType = picked.mimeType ?? 'image/jpeg';
        selectedProfileImage = 'data:$mimeType;base64,${base64Encode(bytes)}';
      } else {
        selectedProfileImage = picked.path;
      }

      if (!mounted) return;
      if (player != null) {
        final updatedPlayer =
            player.copyWith(profileImage: selectedProfileImage);
        playerProvider.setPlayer(updatedPlayer);
        await authService.savePlayer(updatedPlayer);
      }
      onSelected?.call(selectedProfileImage);
      setState(() {
        profileImage = kIsWeb ? null : File(selectedProfileImage);
      });
    }
  }

  void _showEditDialog() async {
    final controller = TextEditingController(text: currentUsername);
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    final initialPlayer = playerProvider.currentPlayer;
    final countryController =
        TextEditingController(text: initialPlayer?.country ?? '');
    String selectedProfileImage = initialPlayer?.profileImage.isNotEmpty == true
        ? initialPlayer!.profileImage
        : 'assets/images/default_avatar.png';
    const demoAvatars = [
      'assets/images/default_avatar.png',
      'assets/images/profile_pic.png',
      'assets/images/computer_avatar.png',
    ];
    String? localError;
    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF0D2B6B),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text(
                'Edit Profile',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () async {
                      await _pickImage(
                        onSelected: (image) {
                          setDialogState(() {
                            selectedProfileImage = image;
                          });
                        },
                      );
                    },
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFFFD54F),
                              width: 3,
                            ),
                          ),
                          child: ClipOval(
                            child: AvatarWidget(
                              username: currentUsername,
                              profileImage: selectedProfileImage,
                              localImage: profileImage,
                              radius: 46,
                            ),
                          ),
                        ),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1565C0),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: demoAvatars.map((avatar) {
                      final isSelected = selectedProfileImage == avatar;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: GestureDetector(
                          onTap: () {
                            setDialogState(() {
                              selectedProfileImage = avatar;
                            });
                          },
                          child: Container(
                            width: 52,
                            height: 52,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFFFFD54F)
                                    : Colors.white24,
                                width: isSelected ? 3 : 1,
                              ),
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                avatar,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Choose a demo avatar or add a photo',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Enter username',
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF4FC3F7)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFF4FC3F7), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: [
                      '',
                      'India',
                      'United States',
                      'United Kingdom',
                      'Canada',
                      'Australia',
                      'Japan',
                      'Germany',
                      'France',
                    ].contains(countryController.text)
                        ? countryController.text
                        : '',
                    dropdownColor: const Color(0xFF102A43),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Country',
                      labelStyle: const TextStyle(color: Colors.white70),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: '', child: Text('🌍 Earth')),
                      DropdownMenuItem(
                          value: 'India', child: Text('🇮🇳 India')),
                      DropdownMenuItem(
                          value: 'United States',
                          child: Text('🇺🇸 United States')),
                      DropdownMenuItem(
                          value: 'United Kingdom',
                          child: Text('🇬🇧 United Kingdom')),
                      DropdownMenuItem(
                          value: 'Canada', child: Text('🇨🇦 Canada')),
                      DropdownMenuItem(
                          value: 'Australia', child: Text('🇦🇺 Australia')),
                      DropdownMenuItem(
                          value: 'Japan', child: Text('🇯🇵 Japan')),
                      DropdownMenuItem(
                          value: 'Germany', child: Text('🇩🇪 Germany')),
                      DropdownMenuItem(
                          value: 'France', child: Text('🇫🇷 France')),
                    ],
                    onChanged: (value) {
                      countryController.text = value ?? '';
                    },
                  ),
                  if (localError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      localError!,
                      style: const TextStyle(
                          color: Colors.redAccent, fontSize: 13),
                    ),
                  ],
                ],
              ),
              actions: [
                if (!isSaving)
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Cancel',
                        style: TextStyle(color: Colors.white54)),
                  ),
                isSaving
                    ? const CircularProgressIndicator(color: Colors.orange)
                    : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1565C0),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () async {
                          final newUsername = controller.text.trim();
                          if (newUsername.length < 3) {
                            setDialogState(() {
                              localError =
                                  'Username must be at least 3 characters.';
                            });
                            return;
                          }
                          if (!RegExp(r'^[a-zA-Z0-9_]+$')
                              .hasMatch(newUsername)) {
                            setDialogState(() {
                              localError =
                                  'Only alphanumeric & underscore allowed.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                            localError = null;
                          });

                          try {
                            final response = await authService.updateUsername(
                              newUsername,
                              country: countryController.text.trim(),
                              profileImage: selectedProfileImage,
                            );
                            if (response['success'] == true) {
                              if (mounted) {
                                final updatedPlayer =
                                    (response['player'] as Player).copyWith(
                                  profileImage: selectedProfileImage,
                                  country: countryController.text.trim(),
                                );
                                Provider.of<PlayerProvider>(context,
                                        listen: false)
                                    .setPlayer(updatedPlayer);
                                await authService.savePlayer(updatedPlayer);
                                setState(() {
                                  currentUsername = newUsername;
                                });
                              }
                              Navigator.of(dialogContext).pop();
                            }
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                              localError =
                                  e.toString().replaceFirst('Exception: ', '');
                            });
                          }
                        },
                        child: const Text('Save',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                      ),
              ],
            );
          },
        );
      },
    );
  }

  void handleLogout(BuildContext context) async {
    AudioHelper.playLineTapSound(true);
    try {
      Provider.of<SocketService>(context, listen: false).updateUserId(null);
    } catch (e) {
      print('Socket disconnect error: $e');
    }
    await Provider.of<PlayerProvider>(context, listen: false).clearPlayerData();
    await authService.logout();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const AuthToggleScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final player =
        Provider.of<PlayerProvider>(context, listen: false).currentPlayer;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.arcadeCard,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.arcadeText,
              ),
            ),
          ),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFF0A1D4A).withValues(alpha: 0.82),
        child: Stack(
          children: [
            FadeTransition(
              opacity: _fadeAnim,
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 70,
                  left: 16,
                  right: 16,
                  bottom: 30,
                ),
                child: Column(
                  children: [
                    _buildStatisticsPanel(player!),

                    const SizedBox(height: 24),

                    // ── Logout Button ──
                    _buildLogoutBtn(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticsPanel(Player player) {
    final level = player.level;
    final targetXP = _getXPTarget(level);
    final currentLevelXp = (player.xp % targetXP).clamp(0, targetXP);
    final xpProgress =
        targetXP > 0 ? (currentLevelXp / targetXP).clamp(0.0, 1.0) : 0.0;
    final totalFinishedGames = player.wins + player.losses;
    final winRate =
        totalFinishedGames > 0 ? player.wins / totalFinishedGames * 100 : 0.0;
    final streakRating = (player.winStreak.clamp(0, 10) / 10) * 100;
    final performanceRating = ((winRate * 0.5) +
            (player.averageScore.clamp(0, 100) * 0.3) +
            (streakRating * 0.2))
        .clamp(0, 100)
        .round();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1976D2), Color(0xFF0D47A1)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFFD54F), width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 14,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 18),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'STATISTICS',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.yellowAccent,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _buildPlayerCodeCard(player),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF123F91),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white70, width: 2),
              ),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF4FC3F7),
                            width: 3,
                          ),
                        ),
                        child: ClipOval(
                          child: AvatarWidget(
                            username: currentUsername,
                            profileImage: player.profileImage,
                            localImage: profileImage,
                            radius: 38,
                          ),
                        ),
                      ),
                      const Positioned(
                        top: -1,
                        right: -1,
                        child: PlayerOnlineIndicator(size: 17),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentUsername,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (player.country.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_countryFlag(player.country).isNotEmpty)
                                Text(
                                  _countryFlag(player.country),
                                  style: const TextStyle(fontSize: 14),
                                )
                              else
                                const Icon(
                                  Icons.public,
                                  color: Color(0xFF4FC3F7),
                                  size: 15,
                                ),
                              const SizedBox(width: 3),
                              Text(
                                player.country.isEmpty
                                    ? 'Earth'
                                    : player.country,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const GoldCoinIcon(size: 18),
                            const SizedBox(width: 4),
                            Text('${player.coins}',
                                style: const TextStyle(color: Colors.white)),
                            const SizedBox(width: 16),
                            const Icon(Icons.diamond,
                                color: Color(0xFF4FC3F7), size: 18),
                            const SizedBox(width: 4),
                            Text('${player.diamonds}',
                                style: const TextStyle(color: Colors.white)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Level $level',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
                const SizedBox(height: 4),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 18,
                          decoration: BoxDecoration(
                            color: const Color(0xFF263238),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: xpProgress,
                          alignment: Alignment.centerLeft,
                          child: Container(
                            height: 18,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF4FC3F7),
                                  Color(0xFFFFD54F),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFD54F)
                                      .withValues(alpha: 0.45),
                                  blurRadius: 5,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            '$currentLevelXp/$targetXP',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: [
                _statisticsRow(
                    'GAMES WON', player.wins.toString(), Icons.thumb_up),
                _statisticsRow(
                    'GAMES LOST', '${player.losses}', Icons.thumb_down),
                _statisticsRow(
                    'WIN STREAK', '${player.winStreak}', Icons.whatshot),
                _statisticsRow(
                    'BOXES CAPTURED', '${player.totalScore}', Icons.grid_view),
                _statisticsRow('TOTAL MOVES', '0', Icons.swap_horiz),
                _statisticsRow('PERFECT GAMES', '0', Icons.auto_awesome),
                _statisticsRow('TOURNAMENTS WON', '0', Icons.military_tech),
                _statisticsRow(
                    'PERFORMANCE RATING', '$performanceRating', Icons.speed),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF0B397A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF4FC3F7),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _showAccountActionMessage(
                        'Google sign-in is not connected yet.',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF102A43),
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'G',
                            style: TextStyle(
                              color: Color(0xFF4285F4),
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Google',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _showAccountActionMessage(
                        'Google Play Games is not connected yet.',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF102A43),
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.sports_esports_rounded,
                            color: Color(0xFF7CB342),
                            size: 23,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Play Games',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: ElevatedButton.icon(
              onPressed: _showEditDialog,
              icon: const Icon(Icons.edit_document),
              label: const Text('Edit Profile'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFB300),
                foregroundColor: const Color(0xFF102A43),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAccountActionMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _countryFlag(String country) {
    const flags = {
      'India': '🇮🇳',
      'United States': '🇺🇸',
      'United Kingdom': '🇬🇧',
      'Canada': '🇨🇦',
      'Australia': '🇦🇺',
      'Japan': '🇯🇵',
      'Germany': '🇩🇪',
      'France': '🇫🇷',
    };
    return flags[country] ?? '';
  }

  Widget _statisticsRow(String label, String value, IconData icon) {
    return Container(
      height: 42,
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1565C0),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFF4FC3F7), width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFFFD54F), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerCodeCard(Player player) {
    final code = _playerCode.isEmpty ? 'Generating...' : _playerCode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF64B5F6), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_countryFlag(player.country).isNotEmpty)
            Text(
              _countryFlag(player.country),
              style: const TextStyle(fontSize: 20),
            )
          else
            const Icon(
              Icons.public,
              color: Color(0xFF1565C0),
              size: 21,
            ),
          const SizedBox(width: 8),
          const Text(
            'Player ID',
            style: TextStyle(
              color: Color(0xFF455A64),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText(
              code,
              maxLines: 1,
              style: const TextStyle(
                color: Color(0xFF102A43),
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.45,
              ),
            ),
          ),
          IconButton(
            onPressed: _playerCode.isEmpty ? null : _copyPlayerCode,
            tooltip: 'Copy ID',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            icon: const Icon(
              Icons.copy_rounded,
              color: Color(0xFF1565C0),
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  int _getXPTarget(int level) {
    // Linear progression: every next level needs 10 more XP.
    // Level 1: 90 XP, Level 2: 100 XP, Level 3: 110 XP, etc.
    const int baseXP = 90;
    const int xpIncreasePerLevel = 10;
    return baseXP + (math.max(1, level) - 1) * xpIncreasePerLevel;
  }

  Widget _buildAvatarCard(player) {
    final int level = player.level ?? 1;
    final int targetXP = _getXPTarget(level);
    final int rawXP = (player.xp ?? 0).toInt();
    final int currentLevelXp = (rawXP % targetXP).clamp(0, targetXP);
    final double xpPercentage = targetXP > 0
        ? (currentLevelXp / targetXP.toDouble()).clamp(0.0, 1.0)
        : 0.0;
    return Column(
      children: [
        // Avatar with camera edit
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFD54F), width: 3),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFD54F).withValues(alpha: 0.4),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: AvatarWidget(
                  username: currentUsername,
                  profileImage: player.profileImage,
                  localImage: profileImage,
                  radius: 45,
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFF1565C0),
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: const Color(0xFF4FC3F7), width: 1.5),
                ),
                child: const Icon(Icons.camera_alt_rounded,
                    size: 14, color: Colors.white),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Username
        Text(
          currentUsername,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.arcadeText,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),

        // Level badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.goldStart,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: const Color(0xFF4FC3F7).withValues(alpha: 0.5)),
          ),
          child: Text(
            'Level $level',
            style: const TextStyle(
              color: Color(0xFF4FC3F7),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // XP Progress Bar
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('XP Progress',
                    style: TextStyle(
                        color: AppColors.arcadeTextMuted, fontSize: 11)),
                Text('$currentLevelXp / $targetXP XP',
                    style: const TextStyle(
                        color: AppColors.arcadeTextMuted, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 5),
            Stack(
              children: [
                Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: xpPercentage,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF4FC3F7), Color(0xFFFFD54F)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4FC3F7).withValues(alpha: 0.6),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsCard(player) {
    final int totalMatches = (player.wins ?? 0) + (player.losses ?? 0);
    final String avgDisplay = totalMatches > 0
        ? '${(((player.wins ?? 0) / totalMatches) * 100).toStringAsFixed(1)}%'
        : '0.0%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Game Stats'),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _statTile('Wins', (player.wins ?? 0).toString(), '🏆',
                const Color(0xFF66BB6A)),
            _statDivider(),
            _statTile('Losses', (player.losses ?? 0).toString(), '💔',
                const Color(0xFFEF5350)),
            _statDivider(),
            _statTile('Avg', avgDisplay, '⭐', const Color(0xFFFFD54F)),
          ],
        ),
      ],
    );
  }

  Widget _buildMultiplayerCard(player) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Online Multiplayer'),
        const SizedBox(height: 14),
        // Thumbs row - Real exact match counts starting from 0
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _thumbBox(
                '👍', (player.wins ?? 0).toString(), const Color(0xFFFFD54F)),
            const SizedBox(width: 30),
            _thumbBox(
                '👎', (player.losses ?? 0).toString(), const Color(0xFFEF9A9A)),
          ],
        ),
        const SizedBox(height: 14),
        // Game stats row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _emojiStatBox('🏆', '${player.wins ?? 0} Wins'),
          ],
        ),
      ],
    );
  }

  Widget _buildCurrencyCard(player) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Wallet'),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _currencyTile('🪙', 'Coins', player.coins.toString(),
                const Color(0xFFFFD54F)),
            Container(
                width: 1,
                height: 50,
                color: Colors.white.withValues(alpha: 0.15)),
            _currencyTile('💎', 'Diamonds', player.diamonds.toString(),
                const Color(0xFF4FC3F7)),
          ],
        ),
      ],
    );
  }

  Widget _buildLogoutBtn(BuildContext context) {
    return GestureDetector(
      onTap: () => handleLogout(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFB71C1C), Color(0xFFD32F2F)],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withValues(alpha: 0.4),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(
              'Logout',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Reusable Helpers ──

  Widget _gameCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.arcadeCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.arcadeCardBorder,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.24),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.arcadeText,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFFFFD54F),
            fontWeight: FontWeight.bold,
            fontSize: 14,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _statTile(String label, String value, String emoji, Color color) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 3),
        Text(label,
            style: const TextStyle(
                color: AppColors.arcadeTextMuted, fontSize: 11)),
      ],
    );
  }

  Widget _statDivider() {
    return Container(
      width: 1,
      height: 50,
      color: AppColors.arcadeCardBorder,
    );
  }

  Widget _thumbBox(String emoji, String value, Color color) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 34)),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _emojiStatBox(String emoji, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.arcadeCardSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.arcadeCardBorder, width: 1),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.arcadeText,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _currencyTile(String emoji, String label, String value, Color color) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 28)),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 3),
        Text(label,
            style: const TextStyle(
                color: AppColors.arcadeTextMuted, fontSize: 12)),
      ],
    );
  }
}
