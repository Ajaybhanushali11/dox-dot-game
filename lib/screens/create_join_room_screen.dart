import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';

class CreateJoinRoomScreen extends StatefulWidget {
  final ValueChanged<void>? onCreate;
  final void Function(int entryFee, int boardSize)? onCreateWithFee;
  final ValueChanged<String> onJoin;
  final VoidCallback? onInvite;

  const CreateJoinRoomScreen({
    super.key,
    this.onCreate,
    this.onCreateWithFee,
    required this.onJoin,
    this.onInvite,
  });

  @override
  State<CreateJoinRoomScreen> createState() => _CreateJoinRoomScreenState();
}

class _CreateJoinRoomScreenState extends State<CreateJoinRoomScreen> {
  bool isCreate = true;
  int entryFee = 100;
  int boardSize = 5;
  final TextEditingController joinCodeCtrl = TextEditingController();
  static const List<int> feeSequence = [100, 200, 500, 1000, 2500, 5000, 10000];
  int feeIndex = 0;

  @override
  void initState() {
    super.initState();
    entryFee = feeSequence[feeIndex];
  }

  @override
  void dispose() {
    joinCodeCtrl.dispose();
    super.dispose();
  }

  void _handleCreate() {
    if (widget.onCreateWithFee != null) {
      widget.onCreateWithFee!(entryFee, boardSize);
    } else if (widget.onCreate != null) {
      widget.onCreate!(null);
    }
  }

  void _handleJoin() {
    final code = joinCodeCtrl.text.trim();
    if (code.length != 6 || !RegExp(r'^\d{6}$').hasMatch(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Enter the 6-digit room code."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    widget.onJoin(code);
  }

  @override
  Widget build(BuildContext ctx) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Container(
          width: 360,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.arcadeCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.arcadeCardBorder,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 16,
                spreadRadius: 2,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: const Color(0xFF1565C0).withValues(alpha: 0.2),
                blurRadius: 24,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Tab Switcher ─────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.arcadeCardSoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.arcadeCardBorder,
                  ),
                ),
                child: Row(
                  children: [
                    _tabButton("Create Room", isCreate, Icons.add_circle_outline),
                    _tabButton("Join Room", !isCreate, Icons.login_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              if (widget.onInvite != null) ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: widget.onInvite,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text(
                      'INVITE FRIEND',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.arcadeGreen,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(
                          color: Colors.white,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // ── Tab Content ──────────────────────────────────────────
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 250),
                crossFadeState: isCreate
                    ? CrossFadeState.showFirst
                    : CrossFadeState.showSecond,
                firstChild: _buildCreateContent(),
                secondChild: _buildJoinContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabButton(String text, bool selected, IconData icon) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => isCreate = (text == "Create Room")),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [
                      AppColors.arcadeBlueTop,
                      AppColors.arcadeBlueBottom,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  )
                : null,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: const Color(0xFF1976D2).withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? Colors.white
                    : AppColors.arcadeTextMuted,
              ),
              const SizedBox(width: 6),
              Text(
                text,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: selected
                      ? Colors.white
                      : AppColors.arcadeTextMuted,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCreateContent() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.monetization_on_rounded,
                color: Color(0xFFFFD54F), size: 22),
            const SizedBox(width: 8),
            Text(
              "SELECT LOBBY FEE",
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.arcadeText,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Fee counter stepper
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: Icon(
                Icons.remove_circle_outline,
                color: feeIndex > 0 ? const Color(0xFF4FC3F7) : Colors.white24,
                size: 38,
              ),
              onPressed: feeIndex > 0
                  ? () {
                      setState(() {
                        feeIndex--;
                        entryFee = feeSequence[feeIndex];
                      });
                    }
                  : null,
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 28),
              decoration: BoxDecoration(
                color: AppColors.arcadeCardSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.arcadeYellow,
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.monetization_on,
                      color: Color(0xFFFFD54F), size: 24),
                  const SizedBox(width: 8),
                  Text(
                    "$entryFee",
                    style: GoogleFonts.robotoMono(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppColors.arcadeText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              icon: Icon(
                Icons.add_circle_outline,
                color: feeIndex < feeSequence.length - 1
                    ? const Color(0xFF4FC3F7)
                    : Colors.white24,
                size: 38,
              ),
              onPressed: feeIndex < feeSequence.length - 1
                  ? () {
                      setState(() {
                        feeIndex++;
                        entryFee = feeSequence[feeIndex];
                      });
                    }
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 24),

        Text(
          "BOARD SIZE",
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.arcadeText,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [4, 5, 6].map((size) {
            final selected = boardSize == size;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: ChoiceChip(
                label: Text('${size}×$size'),
                selected: selected,
                selectedColor: AppColors.arcadeBlueMid,
                backgroundColor: AppColors.arcadeCardSoft,
                labelStyle: TextStyle(
                    color: selected
                        ? Colors.white
                        : AppColors.arcadeTextMuted,
                    fontWeight: FontWeight.bold),
                onSelected: (_) => setState(() => boardSize = size),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),

        // Create Room Button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.arcadeGreen,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Colors.white, width: 2),
              ),
            ),
            onPressed: _handleCreate,
            icon: const Icon(Icons.videogame_asset_rounded, size: 20),
            label: Text(
              "Create Room",
              style: GoogleFonts.outfit(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildJoinContent() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.vpn_key_rounded,
                color: Color(0xFFFFD54F), size: 20),
            const SizedBox(width: 8),
            Text(
              "ENTER PRIVATE CODE",
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.arcadeText,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Code Input Field
        Container(
          decoration: BoxDecoration(
            color: AppColors.arcadeCardSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.arcadeCardBorder,
              width: 1.5,
            ),
          ),
          child: TextField(
            controller: joinCodeCtrl,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: GoogleFonts.robotoMono(
              color: AppColors.arcadeText,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
            decoration: InputDecoration(
              hintText: "e.g. 123456",
              hintStyle: GoogleFonts.inter(
                color: AppColors.arcadeTextMuted,
                fontSize: 15,
                letterSpacing: 0,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 14,
                horizontal: 16,
              ),
              suffixIcon: IconButton(
                icon: const Icon(Icons.paste_rounded,
                    color: AppColors.arcadeBlueMid, size: 20),
                onPressed: () async {
                  final data = await Clipboard.getData('text/plain');
                  if (data != null && data.text != null) {
                    setState(() {
                      joinCodeCtrl.text = data.text!.trim();
                    });
                  }
                },
              ),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _handleJoin(),
          ),
        ),
        const SizedBox(height: 24),

        // Join Room Button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.arcadeGreen,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Colors.white, width: 2),
              ),
            ),
            onPressed: joinCodeCtrl.text.length == 6 ? _handleJoin : null,
            icon: const Icon(Icons.login_rounded, size: 20),
            label: Text(
              "Join Room",
              style: GoogleFonts.outfit(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
