import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class CreateJoinRoomScreen extends StatefulWidget {
  final ValueChanged<void>? onCreate;
  final void Function(int entryFee)? onCreateWithFee;
  final ValueChanged<String> onJoin;

  const CreateJoinRoomScreen({
    Key? key,
    this.onCreate,
    this.onCreateWithFee,
    required this.onJoin,
  }) : super(key: key);

  @override
  State<CreateJoinRoomScreen> createState() => _CreateJoinRoomScreenState();
}

class _CreateJoinRoomScreenState extends State<CreateJoinRoomScreen> {
  bool isCreate = true;
  int entryFee = 100;
  final TextEditingController joinCodeCtrl = TextEditingController();
  final List<int> coinPresets = [50, 100, 200, 500, 1000];

  @override
  void dispose() {
    joinCodeCtrl.dispose();
    super.dispose();
  }

  void _handleCreate() {
    if (widget.onCreateWithFee != null) {
      widget.onCreateWithFee!(entryFee);
    } else if (widget.onCreate != null) {
      widget.onCreate!(null);
    }
  }

  void _handleJoin() {
    final code = joinCodeCtrl.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter a valid room code."),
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
            color: const Color(0xFF0D2B6B).withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF4FC3F7).withValues(alpha: 0.35),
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
                  color: const Color(0xFF0A192F).withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.blueAccent.withValues(alpha: 0.2),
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
                    colors: [Color(0xFF1976D2), Color(0xFF1565C0)],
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
                color: selected ? Colors.white : Colors.white54,
              ),
              const SizedBox(width: 6),
              Text(
                text,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: selected ? Colors.white : Colors.white54,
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
                color: const Color(0xFFFFD54F),
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Fee counter
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline,
                  color: Color(0xFF4FC3F7), size: 36),
              onPressed: () {
                if (entryFee > 50) setState(() => entryFee -= 50);
              },
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 28),
              decoration: BoxDecoration(
                color: const Color(0xFF0A192F).withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.5),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.monetization_on,
                      color: Color(0xFFFFD54F), size: 22),
                  const SizedBox(width: 6),
                  Text(
                    "$entryFee",
                    style: GoogleFonts.robotoMono(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              icon: const Icon(Icons.add_circle_outline,
                  color: Color(0xFF4FC3F7), size: 36),
              onPressed: () {
                if (entryFee < 5000) setState(() => entryFee += 50);
              },
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Coin Presets Chips
        Wrap(
          spacing: 8,
          children: coinPresets.map((preset) {
            final isSelected = entryFee == preset;
            return ChoiceChip(
              label: Text("₹$preset",
                  style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.white70)),
              selected: isSelected,
              selectedColor: const Color(0xFF1565C0),
              backgroundColor: const Color(0xFF0A192F).withValues(alpha: 0.6),
              side: BorderSide(
                color: isSelected
                    ? const Color(0xFF4FC3F7)
                    : Colors.white.withValues(alpha: 0.15),
              ),
              onSelected: (_) {
                setState(() => entryFee = preset);
              },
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
              backgroundColor: const Color(0xFF1565C0),
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFF4FC3F7), width: 1),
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
                color: const Color(0xFFFFD54F),
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Code Input Field
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0A192F).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF4FC3F7).withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
          child: TextField(
            controller: joinCodeCtrl,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            style: GoogleFonts.robotoMono(
              color: const Color(0xFFFFD54F),
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
            decoration: InputDecoration(
              hintText: "e.g. 123456",
              hintStyle: GoogleFonts.inter(
                color: Colors.white30,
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
                    color: Color(0xFF4FC3F7), size: 20),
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
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFF81C784), width: 1),
              ),
            ),
            onPressed: _handleJoin,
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
