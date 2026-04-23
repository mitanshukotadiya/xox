import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/game_over_dialog.dart';
import 'carrom_physics.dart';

class CarromScreen extends StatefulWidget {
  const CarromScreen({super.key});

  @override
  State<CarromScreen> createState() => _CarromScreenState();
}

class _CarromScreenState extends State<CarromScreen> with SingleTickerProviderStateMixin {
  late CarromPhysics physics;
  late AnimationController _ticker;
  DateTime _lastTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    physics = CarromPhysics();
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
          title: 'MATCH COMPLETE!',
          subtitle: physics.message,
          neonColor: AppColors.neonGold,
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
            double sizeVal = min(constraints.maxWidth, constraints.maxHeight * 0.75);
            Size boardSize = Size(sizeVal, sizeVal);
            
            if (physics.boardSize == Size.zero) {
              physics.initBoard(boardSize);
            }

            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Top HUD
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildScoreHUD('P2 (BLACK)', physics.scoreP2, Colors.purpleAccent),
                      if (physics.queenPocketed) 
                        Icon(Icons.diamond, color: Colors.pinkAccent, size: 30, shadows: [Shadow(color: Colors.pinkAccent.withOpacity(0.8), blurRadius: 10)]),
                      _buildScoreHUD('P1 (WHITE)', physics.scoreP1, Colors.white),
                    ],
                  ),
                ),
                
                Text(
                  physics.message,
                  style: GoogleFonts.orbitron(
                    color: AppColors.neonGold,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    shadows: [const Shadow(color: AppColors.neonGold, blurRadius: 10)]
                  ),
                ),
                const SizedBox(height: 20),

                // Board
                Center(
                  child: Container(
                    width: boardSize.width,
                    height: boardSize.height,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B1B1B),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.brown[700]!, width: 20),
                      boxShadow: [BoxShadow(color: Colors.brown.withOpacity(0.2), blurRadius: 30)],
                    ),
                    child: GestureDetector(
                      onPanUpdate: (details) {
                        if (physics.isPlacingStriker && !physics.isAiming) {
                          physics.slideStriker(details.delta.dx);
                        } else if (physics.isAiming) {
                          physics.updateAim(details.localPosition);
                        }
                      },
                      onPanStart: (details) {
                        if (physics.isPlacingStriker) {
                          physics.startAiming(details.localPosition);
                        }
                      },
                      onPanEnd: (details) {
                        if (physics.isAiming) physics.shoot();
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: CustomPaint(
                          painter: CarromPainter(physics),
                        ),
                      ),
                    ),
                  ),
                ),

                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white54, size: 40),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(height: 20),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildScoreHUD(String label, int score, Color neonColor) {
    return Column(
      children: [
        Text(label, style: GoogleFonts.orbitron(color: Colors.grey, fontSize: 12)),
        Text(
          score.toString(),
          style: GoogleFonts.orbitron(
            color: neonColor,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            shadows: [Shadow(color: neonColor, blurRadius: 10)],
          ),
        ),
      ],
    );
  }
}

class CarromPainter extends CustomPainter {
  final CarromPhysics state;

  CarromPainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Pockets
    final pocketPaint = Paint()..color = Colors.black..style = PaintingStyle.fill;
    double frame = size.width * 0.05;
    List<Offset> pockets = [
      Offset(frame, frame), 
      Offset(size.width - frame, frame), 
      Offset(frame, size.height - frame), 
      Offset(size.width - frame, size.height - frame)
    ];

    for (var p in pockets) {
      canvas.drawCircle(p, state.pocketRadius, pocketPaint);
      canvas.drawCircle(p, state.pocketRadius, Paint()..color = Colors.brown[300]!..style = PaintingStyle.stroke..strokeWidth = 2);
    }

    // 2. Draw Center Decor
    final centerPaint = Paint()..color = Colors.red[900]!.withOpacity(0.5)..style = PaintingStyle.stroke..strokeWidth = 4;
    canvas.drawCircle(Offset(size.width/2, size.height/2), size.width * 0.15, centerPaint);
    canvas.drawCircle(Offset(size.width/2, size.height/2), size.width * 0.17, centerPaint..strokeWidth = 1);

    // 3. Draw Baselines
    final baselinePaint = Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 2;
    double padding = size.height * 0.15;
    // Top
    canvas.drawLine(Offset(size.width * 0.2, padding), Offset(size.width * 0.8, padding), baselinePaint);
    canvas.drawLine(Offset(size.width * 0.2, padding + 10), Offset(size.width * 0.8, padding + 10), baselinePaint);
    // Bottom
    canvas.drawLine(Offset(size.width * 0.2, size.height - padding), Offset(size.width * 0.8, size.height - padding), baselinePaint);
    canvas.drawLine(Offset(size.width * 0.2, size.height - padding - 10), Offset(size.width * 0.8, size.height - padding - 10), baselinePaint);

    // 4. Draw Coins
    for (var coin in state.coins) {
      if (coin.isPocketed) continue;

      final coinPaint = Paint()..style = PaintingStyle.fill;
      
      if (coin.type == CoinType.striker) {
        coinPaint.color = Colors.cyanAccent;
        canvas.drawCircle(Offset(coin.pos.x, coin.pos.y), coin.radius, coinPaint);
        // Striker Inner design
        canvas.drawCircle(Offset(coin.pos.x, coin.pos.y), coin.radius * 0.6, Paint()..color = Colors.black12..style = PaintingStyle.fill);
        canvas.drawCircle(Offset(coin.pos.x, coin.pos.y), coin.radius * 0.3, Paint()..color = Colors.cyan[200]!..style = PaintingStyle.fill);
        
        // Aiming UI if placing
        if (state.isAiming) {
            final aimLine = Paint()..color = Colors.cyanAccent.withOpacity(0.5)..strokeWidth = 2;
            canvas.drawLine(
              Offset(coin.pos.x, coin.pos.y),
              Offset(coin.pos.x - cos(state.aimAngle) * 300, coin.pos.y - sin(state.aimAngle) * 300),
              aimLine
            );
        }

      } else {
        coinPaint.color = coin.color;
        canvas.drawCircle(Offset(coin.pos.x, coin.pos.y), coin.radius, coinPaint);
        
        // Inner ring for design
        final ringColor = coin.type == CoinType.queen ? Colors.white : (coin.type == CoinType.white ? Colors.black26 : Colors.white24);
        canvas.drawCircle(Offset(coin.pos.x, coin.pos.y), coin.radius * 0.6, Paint()..color = ringColor..style = PaintingStyle.stroke..strokeWidth = 2);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
