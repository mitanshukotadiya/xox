import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/game_over_dialog.dart';
import 'hexa_fall_logic.dart';

class HexaFallScreen extends StatefulWidget {
  const HexaFallScreen({super.key});

  @override
  State<HexaFallScreen> createState() => _HexaFallScreenState();
}

class _HexaFallScreenState extends State<HexaFallScreen> {
  final HexaFallLogic _logic = HexaFallLogic();
  Timer? _fallTimer;

  @override
  void initState() {
    super.initState();
    _startGame();
  }

  void _startGame() {
    _logic.init();
    _startTimer();
    setState(() {});
  }

  void _startTimer() {
    _fallTimer?.cancel();
    if (_logic.isGameOver) return;
    
    _fallTimer = Timer.periodic(Duration(milliseconds: _logic.fallSpeedMs), (timer) {
      setState(() {
        _logic.stepDown();
        if (_logic.isGameOver) {
          _gameOver();
        }
      });
    });
  }

  void _gameOver() {
    _fallTimer?.cancel();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => GameOverDialog(
        title: 'GAME OVER',
        subtitle: 'SCORE: ${_logic.score}\nLEVEL: ${_logic.level}',
        neonColor: AppColors.neonOrange,
        onReplay: () {
          _startGame();
        },
        onHome: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  void dispose() {
    _fallTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('HEXA FALL'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Text(
                'Lvl ${_logic.level}',
                style: GoogleFonts.orbitron(color: AppColors.neonOrange, fontWeight: FontWeight.bold),
              ),
            ),
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Score Board
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '${_logic.score}',
                style: GoogleFonts.orbitron(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [const Shadow(color: AppColors.neonOrange, blurRadius: 20)],
                ),
              ),
            ),
            
            // Game Area
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.neonOrange.withOpacity(0.3), width: 2),
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.black54,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return CustomPaint(
                        size: Size(constraints.maxWidth, constraints.maxHeight),
                        painter: HexaGridPainter(_logic),
                      );
                    },
                  ),
                ),
              ),
            ),
            
            // Controls
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 30),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildControlBtn(Icons.arrow_back_ios, () {
                    setState(() => _logic.movePiece(-1));
                  }),
                  _buildControlBtn(Icons.arrow_downward, () {
                    setState(() {
                      _logic.dropFast();
                      if (_logic.isGameOver) _gameOver();
                    });
                  }),
                  _buildControlBtn(Icons.arrow_forward_ios, () {
                    setState(() => _logic.movePiece(1));
                  }),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildControlBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          color: Colors.black,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.neonOrange, width: 2),
          boxShadow: [
            BoxShadow(color: AppColors.neonOrange.withOpacity(0.4), blurRadius: 15)
          ],
        ),
        child: Icon(icon, color: AppColors.neonOrange, size: 30),
      ),
    );
  }
}

class HexaGridPainter extends CustomPainter {
  final HexaFallLogic logic;

  HexaGridPainter(this.logic);

  @override
  void paint(Canvas canvas, Size size) {
    // Calculate hex dimensions correctly
    double hexWidth = size.width / logic.cols;
    double hexRadius = hexWidth / sqrt(3);
    double rowHeight = hexRadius * 1.5; // distance between rows vertically

    for (var node in logic.grid) {
      _drawHex(canvas, node, hexWidth, rowHeight);
    }

    if (logic.fallingPiece != null) {
      _drawHex(canvas, logic.fallingPiece!, hexWidth, rowHeight);
    }
  }

  void _drawHex(Canvas canvas, HexNode node, double hexWidth, double rowHeight) {
    // Odd row offset calculation
    double xOffset = (node.r % 2 != 0) ? hexWidth / 2 : 0;
    
    double cx = (node.q * hexWidth) + hexWidth / 2 + xOffset;
    double cy = (node.r * rowHeight) + rowHeight;
    
    double hexRadius = hexWidth / sqrt(3) * 0.95; // 0.95 for padding

    Path path = Path();
    for (int i = 0; i < 6; i++) {
      double angle_deg = 60 * i - 30; // Pointy topped
      double angle_rad = pi / 180 * angle_deg;
      double px = cx + hexRadius * cos(angle_rad);
      double py = cy + hexRadius * sin(angle_rad);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();

    final fillPaint = Paint()
      ..color = node.color.withOpacity(0.3)
      ..style = PaintingStyle.fill;
    
    final strokePaint = Paint()
      ..color = node.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4);

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
