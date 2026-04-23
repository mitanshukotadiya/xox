import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/game_over_dialog.dart';
import 'crazy_knife_logic.dart';

class CrazyKnifeScreen extends StatefulWidget {
  const CrazyKnifeScreen({super.key});

  @override
  State<CrazyKnifeScreen> createState() => _CrazyKnifeScreenState();
}

class _CrazyKnifeScreenState extends State<CrazyKnifeScreen> with SingleTickerProviderStateMixin {
  late CrazyKnifeLogic logic;
  late AnimationController _ticker;
  DateTime _lastTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    logic = CrazyKnifeLogic();
    logic.initLevel();
    
    _ticker = AnimationController(vsync: this, duration: const Duration(days: 99));
    _ticker.addListener(_updatePhysics);
    _ticker.forward();
  }

  void _updatePhysics() {
    DateTime now = DateTime.now();
    double dt = now.difference(_lastTime).inMilliseconds / 1000.0;
    _lastTime = now;
    if (dt > 0.05) dt = 0.05;

    setState(() {
      logic.update(dt);
      
      if (logic.isGameOver) {
        _ticker.stop();
        _showDialog('KNIFE CRASHED!', AppColors.neonRed, true);
      } else if (logic.isLevelComplete) {
        _ticker.stop();
        _showDialog('LEVEL ${logic.level} BEATEN!', AppColors.neonGreen, false);
      }
    });
  }

  void _showDialog(String title, Color c, bool isOver) {
    Future.delayed(const Duration(milliseconds: 500), () {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => GameOverDialog(
          title: title,
          subtitle: 'SCORE: ${logic.score}',
          neonColor: c,
          onReplay: () {
            setState(() {
              if (isOver) {
                logic.restart();
              } else {
                logic.nextLevel();
              }
              _lastTime = DateTime.now();
              _ticker.forward(from: 0);
            });
          },
          onHome: () {
             Navigator.pop(context);
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          onTap: () {
            if (!logic.isKnifeFlying) logic.throwKnife();
          },
          behavior: HitTestBehavior.opaque,
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('LEVEL ${logic.level}', style: GoogleFonts.orbitron(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    Text('SCORE: ${logic.score}', style: GoogleFonts.orbitron(color: AppColors.neonOrange, fontSize: 20)),
                  ],
                ),
              ),

              // Game Render Area
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: KnifePainter(logic),
                    );
                  },
                ),
              ),

              // Knives Remaining HUD
              Padding(
                padding: const EdgeInsets.only(bottom: 30),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    logic.knivesToThrow, 
                    (index) => const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.0),
                      child: Icon(Icons.arrow_upward, color: Colors.white54, size: 24),
                    )
                  ),
                ),
              ),
              
              // Back Button
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white24, size: 40),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KnifePainter extends CustomPainter {
  final CrazyKnifeLogic state;

  KnifePainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    Offset center = Offset(size.width / 2, size.height * 0.35); // Log positioned higher up
    double logRadius = size.width * 0.25;

    // Draw Attached Knives
    for (var angle in state.attachedKnives) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      // Log rotates, so the knife's world position is its attachment angle + log rotation
      canvas.rotate(angle + state.logRotation);
      
      _drawKnife(canvas, logRadius, false);
      canvas.restore();
    }

    // Draw Log
    final logPaint = Paint()..color = const Color(0xFF8B4513)..style = PaintingStyle.fill;
    final logGlow = Paint()
      ..color = AppColors.neonOrange.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 10);
    
    canvas.drawCircle(center, logRadius, logPaint);
    canvas.drawCircle(center, logRadius, logGlow);
    
    // Draw wood rings (static visual indicating rotation based on anchor dot)
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(state.logRotation);
    canvas.drawCircle(Offset(0, logRadius * 0.6), 8, Paint()..color = Colors.black45);
    canvas.restore();

    // Draw Flying Knife
    if (state.isKnifeFlying) {
      canvas.save();
      // Screen space throwY mapping: 1.0 is bottom of usable screen, 0.0 is center of log.
      double yPos = center.dy + (state.throwY * size.height * 0.5);
      canvas.translate(size.width / 2, yPos);
      canvas.rotate(pi / 2); // default upright relative to log is pi/2
      
      _drawKnife(canvas, 0, true);
      canvas.restore();
    } else if (state.knivesToThrow > 0 && !state.isGameOver && !state.isLevelComplete) {
       // Idle knife ready to throw
       canvas.save();
       double yPos = center.dy + (0.8 * size.height * 0.5);
       canvas.translate(size.width / 2, yPos);
       canvas.rotate(pi / 2);
       _drawKnife(canvas, 0, true);
       canvas.restore();
    }
  }

  void _drawKnife(Canvas canvas, double radiusOffset, bool hasGlow) {
    // Knife is drawn pointing towards origin (0,0). 
    // Start drawing at radiusOffset
    
    double length = 60;
    double width = 8;
    
    Path blade = Path();
    blade.moveTo(radiusOffset, 0); // Tip
    blade.lineTo(radiusOffset + 15, -width / 2);
    blade.lineTo(radiusOffset + length, -width / 2);
    blade.lineTo(radiusOffset + length, width / 2);
    blade.lineTo(radiusOffset + 15, width / 2);
    blade.close();

    final bladePaint = Paint()..color = Colors.grey[300]!;
    canvas.drawPath(blade, bladePaint);

    // Handle
    Rect handleRect = Rect.fromLTWH(radiusOffset + length, -width*0.8, 25, width*1.6);
    canvas.drawRect(handleRect, Paint()..color = Colors.brown[900]!);

    if (hasGlow) {
      canvas.drawPath(blade, Paint()..color = AppColors.neonCyan.withOpacity(0.5)..style = PaintingStyle.stroke..strokeWidth=2..maskFilter=const MaskFilter.blur(BlurStyle.solid, 4));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
