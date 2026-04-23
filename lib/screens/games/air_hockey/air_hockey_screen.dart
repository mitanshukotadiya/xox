import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/game_over_dialog.dart';
import 'air_hockey_physics.dart';

class AirHockeyScreen extends StatefulWidget {
  const AirHockeyScreen({super.key});

  @override
  State<AirHockeyScreen> createState() => _AirHockeyScreenState();
}

class _AirHockeyScreenState extends State<AirHockeyScreen> with SingleTickerProviderStateMixin {
  late AirHockeyPhysics physics;
  late AnimationController _ticker;
  DateTime _lastFrameTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    physics = AirHockeyPhysics();
    
    _ticker = AnimationController(vsync: this, duration: const Duration(days: 99));
    _ticker.addListener(_updatePhysics);
    _ticker.forward();
  }

  void _updatePhysics() {
    if (physics.boardSize == Size.zero || physics.isGameOver) return;
    
    DateTime now = DateTime.now();
    double dt = now.difference(_lastFrameTime).inMilliseconds / 1000.0;
    _lastFrameTime = now;
    
    // Cap dt to prevent massive jumps on lag
    if (dt > 0.05) dt = 0.05; 
    
    setState(() {
      physics.update(dt);
      if (physics.isGameOver) {
        _showGameOver();
      }
    });
  }

  void _showGameOver() {
    _ticker.stop();
    Future.delayed(const Duration(milliseconds: 500), () {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => GameOverDialog(
          title: physics.scoreTop >= physics.winningScore ? 'TOP PLAYER WINS!' : 'BOTTOM PLAYER WINS!',
          subtitle: "${physics.scoreTop}  -  ${physics.scoreBottom}",
          neonColor: physics.scoreTop >= physics.winningScore ? AppColors.neonPurple : AppColors.neonCyan,
          onReplay: () {
            setState(() {
              physics.scoreTop = 0;
              physics.scoreBottom = 0;
              physics.isGameOver = false;
              physics.resetPositions();
              _lastFrameTime = DateTime.now();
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            Size boardSize = Size(constraints.maxWidth, constraints.maxHeight);
            if (physics.boardSize == Size.zero) {
              physics.initBoard(boardSize);
            }

            return Stack(
              children: [
                // Game Board Rendering
                CustomPaint(
                  size: boardSize,
                  painter: AirHockeyPainter(physics),
                ),
                
                // Score Overlay
                Positioned(
                  left: 20,
                  top: constraints.maxHeight / 2 - 100,
                  child: RotatedBox(
                    quarterTurns: 1,
                    child: Text(
                      '${physics.scoreTop}',
                      style: GoogleFonts.orbitron(color: AppColors.neonPurple.withOpacity(0.5), fontSize: 60, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  top: constraints.maxHeight / 2 + 40,
                  child: RotatedBox(
                    quarterTurns: 1,
                    child: Text(
                      '${physics.scoreBottom}',
                      style: GoogleFonts.orbitron(color: AppColors.neonCyan.withOpacity(0.5), fontSize: 60, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                // Touch Zones
                Column(
                  children: [
                    // Top Player Zone
                    Expanded(
                      child: GestureDetector(
                        onPanUpdate: (details) {
                          physics.updatePaddle(true, details.localPosition, details.delta);
                        },
                        behavior: HitTestBehavior.opaque,
                      ),
                    ),
                    // Center divider (visual only)
                    Container(height: 4, color: AppColors.neonRed.withOpacity(0.3)),
                    // Bottom Player Zone
                    Expanded(
                      child: GestureDetector(
                        onPanUpdate: (details) {
                          // Adjust local position by adding half height to Y
                          Offset adjustedPos = Offset(details.localPosition.dx, details.localPosition.dy + constraints.maxHeight / 2);
                          physics.updatePaddle(false, adjustedPos, details.delta);
                        },
                        behavior: HitTestBehavior.opaque,
                      ),
                    ),
                  ],
                ),
                
                // Back Button
                Positioned(
                  top: 10,
                  left: 10,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white54, size: 30),
                    onPressed: () => Navigator.pop(context),
                  ),
                )
              ],
            );
          },
        ),
      ),
    );
  }
}

class AirHockeyPainter extends CustomPainter {
  final AirHockeyPhysics state;

  AirHockeyPainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    final borderPaint = Paint()
      ..color = AppColors.neonRed
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 5);

    // Draw borders (with gaps for goals)
    double hw = size.width / 2;
    double gw = state.goalWidth / 2;
    
    // Top border
    canvas.drawLine(const Offset(0, 0), Offset(hw - gw, 0), borderPaint);
    canvas.drawLine(Offset(hw + gw, 0), Offset(size.width, 0), borderPaint);
    
    // Bottom border
    canvas.drawLine(Offset(0, size.height), Offset(hw - gw, size.height), borderPaint);
    canvas.drawLine(Offset(hw + gw, size.height), Offset(size.width, size.height), borderPaint);
    
    // Side borders
    canvas.drawLine(const Offset(0, 0), Offset(0, size.height), borderPaint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, size.height), borderPaint);

    // Center circle
    canvas.drawCircle(Offset(hw, size.height / 2), size.width * 0.2, borderPaint..color = AppColors.neonRed.withOpacity(0.3));

    // Draw Top Goal Area
    final goalPaint = Paint()..color = AppColors.neonPurple.withOpacity(0.2)..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTRB(hw - gw, 0, hw + gw, 20), goalPaint);
    
    // Draw Bottom Goal Area
    goalPaint.color = AppColors.neonCyan.withOpacity(0.2);
    canvas.drawRect(Rect.fromLTRB(hw - gw, size.height - 20, hw + gw, size.height), goalPaint);

    // Draw Puck
    final puckPaint = Paint()
      ..color = AppColors.neonYellow
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4);
    canvas.drawCircle(Offset(state.puckPos.x, state.puckPos.y), state.puckRadius, puckPaint);

    // Draw Top Paddle
    final topPaddlePaint = Paint()
      ..color = AppColors.neonPurple
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 5);
    canvas.drawCircle(Offset(state.topPaddle.x, state.topPaddle.y), state.paddleRadius, topPaddlePaint);

    // Draw Bottom Paddle
    final bottomPaddlePaint = Paint()
      ..color = AppColors.neonCyan
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 5);
    canvas.drawCircle(Offset(state.bottomPaddle.x, state.bottomPaddle.y), state.paddleRadius, bottomPaddlePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
