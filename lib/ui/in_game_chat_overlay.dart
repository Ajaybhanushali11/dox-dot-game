import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ionicons/ionicons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../game/dot_and_box_game.dart';
import '../provider/player_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_widget.dart';

class InGameChatOverlay extends StatefulWidget {
  final void Function(String message, bool isPrivate) onSendMessage;
  final DotsAndBoxesGame? game;
  final ValueNotifier<List<Map<String, dynamic>>> chatNotifier;
  final VoidCallback onClose;
  final int initialTabIndex;
  final bool allowFreeText;

  const InGameChatOverlay({
    super.key,
    required this.onSendMessage,
    this.game,
    required this.chatNotifier,
    required this.onClose,
    this.initialTabIndex = 0,
    this.allowFreeText = false,
  });

  @override
  State<InGameChatOverlay> createState() => _InGameChatOverlayState();
}

String _displayMessage(String message) {
  final trimmed = message.trim();
  return trimmed.characters.length > 40
      ? '${trimmed.characters.take(40).toString()}...'
      : trimmed;
}

class _InGameChatOverlayState extends State<InGameChatOverlay> {
  late int _selectedTab;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  static const List<String> _quickEmojis = [
    '😀', '😂', '😎', '👍', '👏', '🔥', '❤️', '😮',
    '😢', '🥳', '🎯', '🤝', '⚡', '🏆', '🎲', '🎉',
    '🤩', '💯', '🤫', '😱'
  ];

  static const List<String> _quickMessages = [
    "Hi! 👋",
    "Play fast! ⏱️",
    "Good luck! 🍀",
    "Well played! 👏",
    "Nice move! 🔥",
    "Oops! 😅",
    "Catch me if you can! 🏃",
    "Thanks! 🙏",
    "Good game! 🏆",
    "All the best! ⭐"
  ];

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTabIndex;
    widget.chatNotifier.addListener(_scrollToBottom);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void dispose() {
    widget.chatNotifier.removeListener(_scrollToBottom);
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _sendMessage(String text, {bool isPrivate = false}) {
    if (text.trim().isEmpty) return;
    final trimmed = text.trim();
    final limited =
        trimmed.characters.length > 40
            ? '${trimmed.characters.take(40).toString()}...'
            : trimmed;
    widget.onSendMessage(limited, isPrivate);
    _textController.clear();
    _scrollToBottom();
    widget.onClose();
  }

  String _formatTime(DateTime? time) {
    if (time == null) return "";
    return DateFormat('HH:mm').format(time);
  }

  @override
  Widget build(BuildContext context) {
    final playerProvider = Provider.of<PlayerProvider>(context);
    final localPlayer = playerProvider.currentPlayer;
    final opponentPlayer = widget.game?.player2;
    final screenSize = MediaQuery.of(context).size;

    final double panelWidth = (screenSize.width * 0.78).clamp(280.0, 330.0);
    final double panelHeight = (screenSize.height * 0.58).clamp(380.0, 450.0);

    return Material(
      color: Colors.transparent,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: Container(
            width: panelWidth,
            height: panelHeight,
            decoration: BoxDecoration(
              color: AppColors.arcadeCard,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.arcadeCardBorder,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: const Color(0xFF1565C0).withValues(alpha: 0.25),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              children: [
                // ── Top Bar: Tabs & Close Button ─────────────────────────────
                _buildTopBar(),

                // ── Content Area: Tab 0 (Chat) or Tab 1 (Emoji/Reactions) with Smooth Transition ───
                Expanded(
                  child: AnimatedCrossFade(
                    duration: const Duration(milliseconds: 220),
                    firstCurve: Curves.easeOut,
                    secondCurve: Curves.easeIn,
                    crossFadeState: _selectedTab == 0
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    firstChild: SizedBox(
                      height: panelHeight - 110,
                      child: _buildChatContent(localPlayer, opponentPlayer),
                    ),
                    secondChild: SizedBox(
                      height: panelHeight - 110,
                      child: _buildReactionsContent(),
                    ),
                  ),
                ),

                // ── Bottom Docked Input Field (Buddies only) ───────────────
                if (widget.allowFreeText) _buildInputArea(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Top Bar with Tab Switcher & Close "X" Button ────────────────────────────
  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.arcadeCardSoft,
        border: Border(
          bottom: BorderSide(
            color: AppColors.arcadeCardBorder,
          ),
        ),
      ),
      child: Row(
        children: [
          // Chat Tab Button (Speech bubble icon)
          _buildTabButton(
            index: 0,
            icon: Ionicons.chatbubble,
            label: "Quick Chat",
          ),
          const SizedBox(width: 8),

          // Emoji / Reactions Tab Button (Smiley icon)
          _buildTabButton(
            index: 1,
            icon: Ionicons.happy,
            label: "Stickers",
          ),

          const Spacer(),

          // Small "X" Close Button
          GestureDetector(
            onTap: widget.onClose,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: const Color(0xFFD32F2F).withValues(alpha: 0.85),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.3),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final bool isSelected = _selectedTab == index;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.arcadeBlueMid
              : AppColors.arcadeCardSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.arcadeBlueMid
                : AppColors.arcadeCardBorder,
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected
                  ? AppColors.arcadeYellow
                  : AppColors.arcadeTextMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                color: isSelected
                    ? Colors.white
                    : AppColors.arcadeTextMuted,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Tab 0: Chat Message History with System Message ────────────────────────
  Widget _buildChatContent(dynamic localPlayer, dynamic opponentPlayer) {
    return Column(
      children: [
        // ── System Message Moderation Bubble at Top ─────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.arcadeCardSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.arcadeCardBorder,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 13,
                      color: Color(0xFFFFD54F),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      "System message",
                      style: GoogleFonts.inter(
                        color: AppColors.arcadeText,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  "Please keep chats friendly and civil. You can mute other players from their profile.",
                  style: GoogleFonts.inter(
                    color: AppColors.arcadeTextMuted,
                    fontSize: 10.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Message History List ─────────────────────────────────────────────
        Expanded(
          child: ValueListenableBuilder<List<Map<String, dynamic>>>(
            valueListenable: widget.chatNotifier,
            builder: (context, messages, child) {
              if (messages.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      "Say hi to ${opponentPlayer?.username ?? 'your opponent'}!",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        color: Colors.white38,
                        fontStyle: FontStyle.italic,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                );
              }

              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  final isMe = (localPlayer != null &&
                          msg['playerId'] == localPlayer.id) ||
                      (widget.game?.localPlayerId != null &&
                          msg['playerId'] == widget.game?.localPlayerId);

                  final String avatarUrl = isMe
                      ? (localPlayer?.profileImage ??
                          widget.game?.player1?.profileImage ??
                          '')
                      : (opponentPlayer?.profileImage ??
                          widget.game?.player2?.profileImage ??
                          '');
                  final String username = isMe
                      ? "You"
                      : (opponentPlayer?.username ??
                          widget.game?.player2?.username ??
                          'Opponent');
                  final String avatarUsername = isMe
                      ? (localPlayer?.username ??
                          widget.game?.player1?.username ??
                          username)
                      : username;

                  return _buildMessageBubble(
                    msg['message'] ?? '',
                    isMe,
                    avatarUrl,
                    avatarUsername,
                    username,
                    msg['timestamp'] as DateTime?,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ── Tab 1: Emoji Reactions & Quick Phrases Grid ─────────────────────────────
  Widget _buildReactionsContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section 1: Quick Emojis
          Row(
            children: [
              const Icon(
                Ionicons.sparkles,
                size: 13,
                color: Color(0xFFFFD54F),
              ),
              const SizedBox(width: 5),
              Text(
                "Quick Emojis",
                style: GoogleFonts.inter(
                  color: const Color(0xFFFFD54F),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickEmojis.map((emoji) {
              return GestureDetector(
                onTap: () => _sendMessage(emoji),
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    emoji,
                    style: const TextStyle(
                      fontSize: 22,
                      fontFamilyFallback: [
                        'Noto Color Emoji',
                        'Apple Color Emoji',
                        'Segoe UI Emoji',
                        'sans-serif'
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 14),

          // Section 2: Quick Phrases
          Row(
            children: [
              const Icon(
                Ionicons.chatbubbles_outline,
                size: 13,
                color: Color(0xFFFFD54F),
              ),
              const SizedBox(width: 5),
              Text(
                "Quick Chat",
                style: GoogleFonts.inter(
                  color: const Color(0xFFFFD54F),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Wrap(
            spacing: 6,
            runSpacing: 7,
            children: _quickMessages.map((phrase) {
              return GestureDetector(
                onTap: () => _sendMessage(phrase),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.arcadeCardSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.arcadeCardBorder,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    phrase,
                    style: GoogleFonts.inter(
                      color: AppColors.arcadeText,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      textStyle: const TextStyle(
                        fontFamilyFallback: [
                          'Noto Color Emoji',
                          'Apple Color Emoji',
                          'Segoe UI Emoji',
                          'sans-serif'
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Regular Chat Message Bubble ─────────────────────────────────────────────
  Widget _buildMessageBubble(
    String message,
    bool isMe,
    String avatarUrl,
    String avatarUsername,
    String username,
    DateTime? timestamp,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) _buildAvatarCircle(avatarUrl, avatarUsername),
          if (!isMe) const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                // Sender Username in accent color
                Padding(
                  padding: const EdgeInsets.only(bottom: 2, left: 4, right: 4),
                  child: Text(
                    username,
                    style: GoogleFonts.inter(
                      color: isMe
                          ? const Color(0xFF81D4FA)
                          : const Color(0xFFFFD54F),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                // Message Bubble
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isMe
                        ? const Color(0xFF1565C0).withValues(alpha: 0.90)
                        : const Color(0xFF12284D).withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(14).copyWith(
                      bottomRight: isMe ? const Radius.circular(3) : null,
                      bottomLeft: !isMe ? const Radius.circular(3) : null,
                    ),
                    border: Border.all(
                      color: isMe
                          ? const Color(0xFF4FC3F7).withValues(alpha: 0.4)
                          : Colors.white.withValues(alpha: 0.12),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: (message.trim().characters.length <= 4 && message.trim().runes.any((r) => r > 0x2000))
                      ? Text(
                          message,
                          style: const TextStyle(
                            fontSize: 24,
                            fontFamilyFallback: [
                              'Noto Color Emoji',
                              'Apple Color Emoji',
                              'Segoe UI Emoji',
                              'sans-serif'
                            ],
                          ),
                        )
                      : Text(
                          _displayMessage(message),
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 12.5,
                            height: 1.3,
                            textStyle: const TextStyle(
                              fontFamilyFallback: [
                                'Noto Color Emoji',
                                'Apple Color Emoji',
                                'Segoe UI Emoji',
                                'sans-serif'
                              ],
                            ),
                          ),
                        ),
                ),

                // Timestamp
                if (timestamp != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                    child: Text(
                      _formatTime(timestamp),
                      style: GoogleFonts.inter(
                        color: Colors.white38,
                        fontSize: 9,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (isMe) const SizedBox(width: 6),
          if (isMe) _buildAvatarCircle(avatarUrl, avatarUsername),
        ],
      ),
    );
  }

  Widget _buildAvatarCircle(String url, String username) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF4FC3F7).withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: AvatarWidget(
        username: username,
        profileImage: url,
        radius: 12,
      ),
    );
  }

  // ── Bottom Docked Rounded Pill Input Field ("Type here...") ─────────────────
  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF07162C).withValues(alpha: 0.95),
        border: Border(
          top: BorderSide(
            color: const Color(0xFF2196F3).withValues(alpha: 0.25),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _textController,
              focusNode: _focusNode,
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 12.5,
              ),
              decoration: InputDecoration(
                hintText: "Type here...",
                hintStyle: GoogleFonts.inter(
                  color: Colors.white38,
                  fontSize: 12,
                ),
                filled: true,
                fillColor: Colors.black.withValues(alpha: 0.35),
                isDense: true,
                counterText: '',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide(
                    color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide(
                    color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(
                    color: Color(0xFF2196F3),
                    width: 1.5,
                  ),
                ),
              ),
              onSubmitted: (text) =>
                  _sendMessage(text, isPrivate: false),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () =>
                _sendMessage(_textController.text, isPrivate: false),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2196F3), Color(0xFF1565C0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2196F3).withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Ionicons.send,
                color: Colors.white,
                size: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
