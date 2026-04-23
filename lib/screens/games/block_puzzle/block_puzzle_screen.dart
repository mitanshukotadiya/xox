import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/game_over_dialog.dart';
import 'block_puzzle_logic.dart';

class BlockPuzzleScreen extends StatefulWidget {
  const BlockPuzzleScreen({super.key});

  @override
  State<BlockPuzzleScreen> createState() => _BlockPuzzleScreenState();
}

class _BlockPuzzleScreenState extends State<BlockPuzzleScreen> {
  final BlockPuzzleLogic _logic = BlockPuzzleLogic();
  GlobalKey _boardKey = GlobalKey();
  
  // Drag state
  int? _draggingShapeIndex;
  Offset? _dragPosition;
  
  @override
  void initState() {
    super.initState();
    _logic.init();
  }

  void _showGameOver() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => GameOverDialog(
        title: 'OUT OF MOVES',
        subtitle: 'SCORE: ${_logic.score}',
        neonColor: AppColors.neonPurple,
        onReplay: () {
          setState(() {
            _logic.init();
          });
        },
        onHome: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('BLOCK PUZZLE'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Score HUD
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '${_logic.score}',
                style: GoogleFonts.orbitron(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [const Shadow(color: AppColors.neonCyan, blurRadius: 20)],
                ),
              ),
            ),
            if (_logic.combo > 1) 
              Text('COMBO x${_logic.combo}!', style: GoogleFonts.orbitron(color: AppColors.neonGold, fontWeight: FontWeight.bold)),

            // 10x10 Board
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    key: _boardKey,
                    decoration: BoxDecoration(
                      color: const Color(0xFF111111),
                      border: Border.all(color: Colors.white30, width: 2),
                      boxShadow: [BoxShadow(color: AppColors.neonCyan.withOpacity(0.2), blurRadius: 30)],
                    ),
                    child: Stack(
                      children: [
                        // Static grid lines
                        CustomPaint(
                          size: const Size.square(double.infinity),
                          painter: GridPainter(),
                        ),
                        // Placed blocks
                        LayoutBuilder(
                          builder: (cntx, constraints) {
                            double cellSize = constraints.maxWidth / _logic.boardSize;
                            List<Widget> blocks = [];
                            
                            for (int r = 0; r < _logic.boardSize; r++) {
                              for (int c = 0; c < _logic.boardSize; c++) {
                                if (_logic.board[r][c] != null) {
                                  blocks.add(Positioned(
                                    left: c * cellSize,
                                    top: r * cellSize,
                                    width: cellSize,
                                    height: cellSize,
                                    child: _buildCell(_logic.board[r][c]!),
                                  ));
                                }
                              }
                            }
                            return Stack(children: blocks);
                          },
                        ),
                        
                        // Overlay for preview if dragging
                        if (_draggingShapeIndex != null && _dragPosition != null)
                           _buildDragPreview(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            
            // Available Shapes (Bottom area)
            Container(
              height: 150,
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(3, (index) {
                  PuzzleShape? shape = _logic.availableShapes[index];
                  if (shape == null) return const SizedBox(width: 80);
                  
                  return GestureDetector(
                    onPanStart: (details) {
                      setState(() {
                         _draggingShapeIndex = index;
                         _dragPosition = details.globalPosition;
                      });
                    },
                    onPanUpdate: (details) {
                      setState(() {
                         _dragPosition = details.globalPosition;
                      });
                    },
                    onPanEnd: (details) {
                       _handleDrop();
                    },
                    child: Opacity(
                      opacity: _draggingShapeIndex == index ? 0.2 : 1.0,
                      child: _buildShapeWidget(shape),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShapeWidget(PuzzleShape shape) {
    double blockSize = 20.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(shape.rows, (r) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(shape.cols, (c) {
            bool isBlock = shape.matrix[r][c] == 1;
            return Container(
              width: blockSize,
              height: blockSize,
              margin: const EdgeInsets.all(1),
              decoration: isBlock ? BoxDecoration(
                color: shape.color.withOpacity(0.8),
                borderRadius: BorderRadius.circular(2),
                border: Border.all(color: shape.color, width: 1),
                boxShadow: [BoxShadow(color: shape.color.withOpacity(0.5), blurRadius: 4)]
              ) : null,
            );
          }),
        );
      }),
    );
  }

  Widget _buildCell(Color color) {
    return Container(
      margin: const EdgeInsets.all(0.5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.9),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: Colors.white24, width: 1),
        boxShadow: [BoxShadow(color: color.withOpacity(0.5), blurRadius: 5)],
      ),
    );
  }

  Widget _buildDragPreview() {
    // Requires mapping global touch position to board local position
    RenderBox? box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || _dragPosition == null || _draggingShapeIndex == null) return const SizedBox();
    
    Offset localPos = box.globalToLocal(_dragPosition!);
    double cellSize = box.size.width / _logic.boardSize;
    
    PuzzleShape shape = _logic.availableShapes[_draggingShapeIndex!]!;
    
    // Offset standard drag so finger isn't hiding the block (shift up and left)
    double dragOffsetX = shape.cols * cellSize / 2;
    double dragOffsetY = shape.rows * cellSize + 20;
    
    double snapX = localPos.dx - dragOffsetX;
    double snapY = localPos.dy - dragOffsetY;
    
    int c = (snapX / cellSize).round();
    int r = (snapY / cellSize).round();
    
    // Only draw preview if it's over the board bounds roughly
    if (c >= -2 && c <= _logic.boardSize && r >= -2 && r <= _logic.boardSize) {
      bool fits = _logic.canFit(shape, r, c);
      
      return Positioned(
        left: c * cellSize,
        top: r * cellSize,
        child: Opacity(
          opacity: fits ? 0.7 : 0.3, 
          child: Transform.scale(
            scale: cellSize / 20.0, // Scale UI widget to match board cell size
            alignment: Alignment.topLeft,
            child: _buildShapeWidget(shape)
          )
        ),
      );
    }
    return const SizedBox();
  }

  void _handleDrop() {
    if (_draggingShapeIndex == null || _dragPosition == null) return;
    
    RenderBox? box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null) {
      Offset localPos = box.globalToLocal(_dragPosition!);
      double cellSize = box.size.width / _logic.boardSize;
      
      PuzzleShape shape = _logic.availableShapes[_draggingShapeIndex!]!;
      double dragOffsetX = shape.cols * cellSize / 2;
      double dragOffsetY = shape.rows * cellSize + 20;

      int c = ((localPos.dx - dragOffsetX) / cellSize).round();
      int r = ((localPos.dy - dragOffsetY) / cellSize).round();
      
      bool placed = _logic.placeShape(_draggingShapeIndex!, r, c);
      if (placed && _logic.isGameOver) {
        _showGameOver();
      }
    }
    
    setState(() {
      _draggingShapeIndex = null;
      _dragPosition = null;
    });
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    int lines = 10;
    double cellSize = size.width / lines;
    final paint = Paint()..color = Colors.white10..strokeWidth = 1;
    
    for (int i = 1; i < lines; i++) {
       canvas.drawLine(Offset(0, i * cellSize), Offset(size.width, i * cellSize), paint);
       canvas.drawLine(Offset(i * cellSize, 0), Offset(i * cellSize, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
