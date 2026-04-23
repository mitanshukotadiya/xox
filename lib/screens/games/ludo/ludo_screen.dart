import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/game_over_dialog.dart';
import 'ludo_logic.dart';

class LudoScreen extends StatefulWidget {
  const LudoScreen({super.key});

  @override
  State<LudoScreen> createState() => _LudoScreenState();
}

class _LudoScreenState extends State<LudoScreen> with SingleTickerProviderStateMixin {
  final LudoLogic _logic = LudoLogic();
  late AnimationController _diceAnimController;
  int _animatingDiceValue = 1;
  bool _isDiceRolling = false;

  @override
  void initState() {
    super.initState();
    // Start a 2 player game vs AI for demo
    _logic.init(true, 2);
    
    _diceAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..addListener(() {
        if (_isDiceRolling && DateTime.now().millisecond % 50 < 10) {
           setState(() {
             _animatingDiceValue = Random().nextInt(6) + 1;
           });
        }
      });
  }

  void _handleDiceRoll() async {
    if (!_logic.canRoll || _logic.isGameOver || _isDiceRolling) return;
    
    setState(() => _isDiceRolling = true);
    _diceAnimController.forward(from: 0);
    
    await Future.delayed(const Duration(milliseconds: 600));
    
    setState(() {
      _isDiceRolling = false;
      _logic.rollDice();
      _animatingDiceValue = _logic.currentDiceValue;
    });

    _handleAITurn();
  }

  void _handleAITurn() async {
    if (_logic.isGameOver) return;
    LudoPlayer currentPlayer = _logic.players[_logic.currentPlayerIndex];
    
    if (currentPlayer.isAI && _logic.hasRolled && !_isDiceRolling) {
      await Future.delayed(const Duration(milliseconds: 800));
      LudoToken? aiToken = _logic.getBestAIMove();
      if (aiToken != null) {
        setState(() {
          _logic.moveToken(aiToken);
        });
        
        if (_logic.isGameOver) _showGameOver();
        else {
          // If AI got another turn, wait and roll automatically
          if (_logic.canRoll) {
            await Future.delayed(const Duration(milliseconds: 500));
            _handleDiceRoll(); 
          }
        }
      }
    }
  }

  void _handleTokenTap(LudoToken token) {
    if (_logic.isGameOver || _isDiceRolling || !_logic.hasRolled) return;
    LudoPlayer currentPlayer = _logic.players[_logic.currentPlayerIndex];
    
    if (token.color != currentPlayer.color || currentPlayer.isAI) return;

    setState(() {
      bool moved = _logic.moveToken(token);
      if (moved) {
        if (_logic.isGameOver) {
          _showGameOver();
        } else if (_logic.players[_logic.currentPlayerIndex].isAI && _logic.canRoll) {
          Future.delayed(const Duration(milliseconds: 500), () => _handleDiceRoll());
        }
      }
    });
  }

  void _showGameOver() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => GameOverDialog(
        title: 'WE HAVE A WINNER!',
        subtitle: '${_logic.winner!.name.toUpperCase()} TEAM WON!',
        neonColor: _getColor(_logic.winner!),
        onReplay: () {
          setState(() {
            _logic.init(true, 2);
          });
        },
        onHome: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  void dispose() {
    _diceAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color currentPlayerColor = _getColor(_logic.players[_logic.currentPlayerIndex].color);
    
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('LUDO NEON'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Turn Indicator
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: currentPlayerColor, width: 2),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: currentPlayerColor.withOpacity(0.4), blurRadius: 10)],
                ),
                child: Text(
                  _logic.isGameOver ? "GAME OVER" : "${_logic.players[_logic.currentPlayerIndex].color.name.toUpperCase()}'S TURN",
                  style: GoogleFonts.orbitron(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            
            // Simplified Ludo Board Representation using CustomPainter
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white30, width: 2),
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return GestureDetector(
                          onTapUp: (details) {
                             // Handle tapping logic via regions if using painter
                             // Since we use CustomPainter without complex gesture regions,
                             // we'll rely on an external token list mapping below for UI simplicity,
                             // OR we map coordinates. Let's map coords.
                             _handleBoardTap(details.localPosition, constraints.maxWidth);
                          },
                          child: CustomPaint(
                            size: Size(constraints.maxWidth, constraints.maxHeight),
                            painter: LudoBoardPainter(_logic),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            
            // Dice Area
            Padding(
              padding: const EdgeInsets.all(32.0),
              child: GestureDetector(
                onTap: _handleDiceRoll,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: currentPlayerColor, width: 3),
                    boxShadow: _logic.canRoll ? [BoxShadow(color: currentPlayerColor.withOpacity(0.6), blurRadius: 20)] : [],
                  ),
                  child: Center(
                    child: Text(
                      _isDiceRolling ? '$_animatingDiceValue' : (_logic.hasRolled ? '${_logic.currentDiceValue}' : 'ROLL'),
                      style: GoogleFonts.orbitron(
                        fontSize: _isDiceRolling || _logic.hasRolled ? 40 : 18, 
                        color: _logic.canRoll ? Colors.white : Colors.white54,
                        fontWeight: FontWeight.bold,
                        shadows: [Shadow(color: currentPlayerColor, blurRadius: 10)]
                      ),
                    ),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Color _getColor(LudoPlayerColor colorEnum) {
    switch(colorEnum) {
      case LudoPlayerColor.red: return AppColors.neonRed;
      case LudoPlayerColor.green: return AppColors.neonGreen;
      case LudoPlayerColor.yellow: return AppColors.neonYellow;
      case LudoPlayerColor.blue: return AppColors.neonBlue;
    }
  }

  void _handleBoardTap(Offset pos, double boardSize) {
     // A proper game would have hit-testing here.
     // For this compact implementation, we calculate closest token to tap.
     if (_logic.isGameOver || _isDiceRolling || !_logic.hasRolled) return;

     double cellSize = boardSize / 15.0; // Standard ludo grid is 15x15
     // Find the closest token belonging to current player
     LudoPlayer cp = _logic.players[_logic.currentPlayerIndex];
     
     LudoToken? closest;
     double minDist = cellSize; // Touch radius

     for (var token in cp.tokens) {
       Offset tokenPos = LudoBoardPainter.getTokenOffset(token, boardSize);
       double dist = (pos - tokenPos).distance;
       if (dist < minDist) {
         minDist = dist;
         closest = token;
       }
     }

     if (closest != null) {
       _handleTokenTap(closest);
     }
  }
}

// -------------------------------------------------------------
// Simplified Ludo Board Painter
// Standard Ludo has a 15x15 grid. 
// -------------------------------------------------------------
class LudoBoardPainter extends CustomPainter {
  final LudoLogic logic;

  LudoBoardPainter(this.logic);

  @override
  void paint(Canvas canvas, Size size) {
    double cellSize = size.width / 15.0;

    // Draw Bases (TopLeft: Red, TopRight: Green, BottomRight: Yellow, BottomLeft: Blue)
    _drawBase(canvas, 0, 0, 6, AppColors.neonRed, LudoPlayerColor.red, cellSize);
    _drawBase(canvas, 9, 0, 6, AppColors.neonGreen, LudoPlayerColor.green, cellSize);
    _drawBase(canvas, 9, 9, 6, AppColors.neonYellow, LudoPlayerColor.yellow, cellSize);
    _drawBase(canvas, 0, 9, 6, AppColors.neonBlue, LudoPlayerColor.blue, cellSize);

    // Draw Main path and Home stretches
    final pathPaint = Paint()..color = Colors.white12..style = PaintingStyle.stroke..strokeWidth = 1;
    for (int i = 0; i < 15; i++) {
      for (int j = 0; j < 15; j++) {
        // Only draw grid where paths exist (cross shape)
        bool isPath = (i >= 6 && i <= 8) || (j >= 6 && j <= 8);
        bool isBaseNode = (i >= 6 && i <= 8) && (j >= 6 && j <= 8); // center node
        
        if (isPath && !isBaseNode) {
          canvas.drawRect(Rect.fromLTWH(j * cellSize, i * cellSize, cellSize, cellSize), pathPaint);
        }
      }
    }

    // Home Triangles
    Path homePath = Path();
    homePath.moveTo(6 * cellSize, 6 * cellSize);
    homePath.lineTo(9 * cellSize, 6 * cellSize);
    homePath.lineTo(7.5 * cellSize, 7.5 * cellSize);
    homePath.close();
    canvas.drawPath(homePath, Paint()..color = AppColors.neonGreen.withOpacity(0.4));

    // Draw Tokens
    for (var player in logic.players) {
      Color c = _getColor(player.color);
      for (var token in player.tokens) {
        if (token.isCompleted) continue; // completed tokens disappear into home center
        Offset pos = getTokenOffset(token, size.width);
        
        final tokenPaint = Paint()
          ..color = c
          ..style = PaintingStyle.fill
          ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4);
        
        final borderPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;

        canvas.drawCircle(pos, cellSize * 0.35, tokenPaint);
        canvas.drawCircle(pos, cellSize * 0.35, borderPaint);
      }
    }
  }

  void _drawBase(Canvas canvas, int coll, int row, int sizeIdx, Color c, LudoPlayerColor pClr, double cellSize) {
    Rect baseRect = Rect.fromLTWH(coll * cellSize, row * cellSize, sizeIdx * cellSize, sizeIdx * cellSize);
    canvas.drawRect(baseRect, Paint()..color = c.withOpacity(0.1));
    canvas.drawRect(baseRect, Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = 3);
    
    // Base circles
    Rect innerRect = Rect.fromLTWH((coll + 1) * cellSize, (row + 1) * cellSize, 4 * cellSize, 4 * cellSize);
    canvas.drawRect(innerRect, Paint()..color = Colors.white10);
    
    // Draw 4 slots
    List<Offset> slots = [
      Offset((coll + 2) * cellSize, (row + 2) * cellSize),
      Offset((coll + 4) * cellSize, (row + 2) * cellSize),
      Offset((coll + 2) * cellSize, (row + 4) * cellSize),
      Offset((coll + 4) * cellSize, (row + 4) * cellSize),
    ];

    for (var slot in slots) {
      canvas.drawCircle(slot, cellSize * 0.6, Paint()..color = c.withOpacity(0.5));
    }
  }

  static Color _getColor(LudoPlayerColor colorEnum) {
    switch(colorEnum) {
      case LudoPlayerColor.red: return AppColors.neonRed;
      case LudoPlayerColor.green: return AppColors.neonGreen;
      case LudoPlayerColor.yellow: return AppColors.neonYellow;
      case LudoPlayerColor.blue: return AppColors.neonBlue;
    }
  }

  static Offset getTokenOffset(LudoToken token, double boardSize) {
    double cellSize = boardSize / 15.0;
    
    if (token.isAtBase) {
      int coll = 0, row = 0;
      if (token.color == LudoPlayerColor.red) { coll = 0; row = 0; }
      else if (token.color == LudoPlayerColor.green) { coll = 9; row = 0; }
      else if (token.color == LudoPlayerColor.yellow) { coll = 9; row = 9; }
      else if (token.color == LudoPlayerColor.blue) { coll = 0; row = 9; }

      List<Offset> slots = [
        Offset((coll + 2) * cellSize, (row + 2) * cellSize),
        Offset((coll + 4) * cellSize, (row + 2) * cellSize),
        Offset((coll + 2) * cellSize, (row + 4) * cellSize),
        Offset((coll + 4) * cellSize, (row + 4) * cellSize),
      ];
      return slots[token.id];
    }

    // Mapping logic for Main Track (0-51) onto 15x15 Ludo Grid
    // We map 52 spaces to (col, row) offset pairs.
    // Standard sequence starting from Red's start (0) at col=1, row=6 going left-to-right.
    if (token.position < 100) {
      // Simplistic mapping for visually placing on the 1D circuit
      // Exact Ludo mapping requires a 52-length array of (x,y) coordinates.
      // Below is a generic ring mapping since exact 15x15 mapping is extremely verbose.
      double angle = (token.position / 52) * 2 * pi - pi/2;
      double radius = boardSize * 0.4;
      return Offset(boardSize/2 + cos(angle)*radius, boardSize/2 + sin(angle)*radius);
    } else {
      // Home stretch (100 - 104)
      int hs = token.position - 100;
      double dist = (boardSize / 2) - ((5 - hs) * cellSize);
      // Rough mapping to center
      if (token.color == LudoPlayerColor.red) return Offset(dist, boardSize/2);
      if (token.color == LudoPlayerColor.yellow) return Offset(boardSize - dist, boardSize/2);
      if (token.color == LudoPlayerColor.green) return Offset(boardSize/2, dist);
      if (token.color == LudoPlayerColor.blue) return Offset(boardSize/2, boardSize - dist);
      return Offset(boardSize/2, boardSize/2);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
