import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/game_over_dialog.dart';
import 'eight_ball_pool_physics.dart';
import '../air_hockey/air_hockey_physics.dart'; // For Vector2D

class EightBallPoolScreen extends StatefulWidget {
  const EightBallPoolScreen({super.key});

  @override
  State<EightBallPoolScreen> createState() => _EightBallPoolScreenState();
}

class _EightBallPoolScreenState extends State<EightBallPoolScreen> with SingleTickerProviderStateMixin {
  late PoolPhysics physics;
  late AnimationController _ticker;
  DateTime _lastTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    physics = PoolPhysics();
    _ticker = AnimationController(vsync: this, duration: const Duration(days: 99));
    _ticker.addListener(_updatePhysics);
    _ticker.forward();
  }

  void _updatePhysics() {
    if (physics.boardSize == Size.zero) return;
    
    DateTime now = DateTime.now();
    double dt = now.difference(_lastTime).inMilliseconds / 1000.0;
    _lastTime = now;
    if (dt > 0.05) dt = 0.05;

    setState(() {
      physics.update(dt);
      
      if (physics.isGameOver && _ticker.isAnimating) {
        _ticker.stop();
        _showGameOver();
      }
    });
  }

  void _showGameOver() {
    Future.delayed(const Duration(milliseconds: 500), () {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => GameOverDialog(
          title: 'GAME OVER',
          subtitle: physics.message,
          neonColor: AppColors.neonPurple,
          onReplay: () {
            setState(() {
              physics.initBoard(physics.boardSize);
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            Size boardSize = Size(constraints.maxWidth, constraints.maxHeight);
            if (physics.boardSize == Size.zero) {
              physics.initBoard(boardSize);
            }

            return Stack(
              children: [
                // Turn Indicator
                Positioned(
                  top: 40,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.neonCyan),
                        boxShadow: [BoxShadow(color: AppColors.neonCyan.withOpacity(0.5), blurRadius: 10)]
                      ),
                      child: Text(
                        physics.message,
                        style: GoogleFonts.orbitron(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),

                // Board and Balls
                Positioned.fill(
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      physics.updateAim(details.localPosition);
                    },
                    onPanEnd: (details) {
                      if (physics.isAiming) physics.shoot();
                    },
                    child: CustomPaint(
                      painter: PoolPainter(physics),
                    ),
                  ),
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

class PoolPainter extends CustomPainter {
  final PoolPhysics state;

  PoolPainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Table
    final tablePaint = Paint()
      ..color = const Color(0xFF0D1B2A)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), tablePaint);

    // Rails / Borders
    final borderPaint = Paint()
      ..color = AppColors.neonBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 5);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), borderPaint);

    // 2. Draw Pockets
    final pocketPaint = Paint()..color = Colors.black..style = PaintingStyle.fill;
    final pocketGlowPaint = Paint()
      ..color = AppColors.neonPink.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4);

    List<Offset> pockets = [
      const Offset(0, 0), Offset(size.width / 2, 0), Offset(size.width, 0),
      Offset(0, size.height), Offset(size.width / 2, size.height), Offset(size.width, size.height)
    ];

    for (var p in pockets) {
      canvas.drawCircle(p, state.pocketRadius, pocketPaint);
      canvas.drawCircle(p, state.pocketRadius, pocketGlowPaint);
    }

    // Head string line
    final linePaint = Paint()..color = Colors.white24..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height * 0.75), Offset(size.width, size.height * 0.75), linePaint);

    // 3. Draw Balls
    for (var ball in state.balls) {
      if (ball.isPocketed) continue;

      final ballPaint = Paint()
        ..color = ball.color
        ..style = PaintingStyle.fill;
      
      canvas.drawCircle(Offset(ball.pos.x, ball.pos.y), ball.radius, ballPaint);

      // Stripe overlay
      if (ball.type == BallType.stripe) {
        final stripePaint = Paint()..color = Colors.white..style = PaintingStyle.fill;
        double h = ball.radius * 0.6;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(ball.pos.x, ball.pos.y), width: ball.radius * 2, height: h),
          stripePaint
        );
      }

      // 8 Ball text / Cue Ball white center
      if (ball.type == BallType.eightBall) {
        _drawText(canvas, '8', Offset(ball.pos.x, ball.pos.y), ball.radius);
      } else if (ball.type == BallType.stripe || ball.type == BallType.solid) {
        final whiteCircle = Paint()..color = Colors.white;
        canvas.drawCircle(Offset(ball.pos.x, ball.pos.y), ball.radius * 0.5, whiteCircle);
        _drawText(canvas, '${ball.id}', Offset(ball.pos.x, ball.pos.y), ball.radius, isBlack: true);
      }

      // Ball Neon Glow Frame
      final glowPaint = Paint()
        ..color = ball.color == Colors.black ? Colors.white54 : ball.color.withOpacity(0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2);
      canvas.drawCircle(Offset(ball.pos.x, ball.pos.y), ball.radius, glowPaint);
    }

    // 4. Draw Cue & Aim Line
    if (state.isAiming && !state.balls[0].isPocketed) {
      PoolBall cueBall = state.balls[0];
      
      // Aim Line (dashed or fading)
      final aimPaint = Paint()
        ..color = Colors.white54
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      
      canvas.drawLine(
        Offset(cueBall.pos.x, cueBall.pos.y),
        Offset(cueBall.pos.x - cos(state.cueAngle) * 300, cueBall.pos.y - sin(state.cueAngle) * 300),
        aimPaint
      );

      // Cue Stick Power indicator
      double stickDist = state.ballRadius + 5 + (state.cuePower * 100);
      double stickLen = 200;

      Offset stickStart = Offset(
        cueBall.pos.x + cos(state.cueAngle) * stickDist,
        cueBall.pos.y + sin(state.cueAngle) * stickDist
      );
      Offset stickEnd = Offset(
        cueBall.pos.x + cos(state.cueAngle) * (stickDist + stickLen),
        cueBall.pos.y + sin(state.cueAngle) * (stickDist + stickLen)
      );

      final stickPaint = Paint()
        ..color = Colors.brown[300]!
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2);
      
      canvas.drawLine(stickStart, stickEnd, stickPaint);
    }
  }

  void _drawText(Canvas canvas, String text, Offset center, double radius, {bool isBlack = false}) {
    final textStyle = TextStyle(
      color: isBlack ? Colors.black : Colors.white, 
      fontSize: radius * 0.8, 
      fontWeight: FontWeight.bold
    );
    final textSpan = TextSpan(text: text, style: textStyle);
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas, 
      Offset(center.dx - (textPainter.width / 2), center.dy - (textPainter.height / 2))
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
