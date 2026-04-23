import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/constants.dart';
import 'neon_button.dart';

class GameOverDialog extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color neonColor;
  final VoidCallback onReplay;
  final VoidCallback onHome;

  const GameOverDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.neonColor,
    required this.onReplay,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.9),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: neonColor.withOpacity(0.8), width: 2),
          boxShadow: [
            BoxShadow(
              color: neonColor.withOpacity(0.4),
              blurRadius: 30,
              spreadRadius: 5,
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.orbitron(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                shadows: [Shadow(color: neonColor, blurRadius: 15)],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.exo2(
                fontSize: 18,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 32),
            NeonButton(
              text: 'PLAY AGAIN',
              icon: Icons.replay,
              neonColor: neonColor,
              width: double.infinity,
              onPressed: () {
                Navigator.pop(context);
                onReplay();
              },
            ),
            const SizedBox(height: 16),
            NeonButton(
              text: 'MAIN MENU',
              icon: Icons.home,
              neonColor: Colors.white54,
              width: double.infinity,
              onPressed: () {
                Navigator.pop(context);
                onHome();
              },
            ),
          ],
        ),
      ),
    );
  }
}
