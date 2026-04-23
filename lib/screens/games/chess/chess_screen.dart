import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/game_over_dialog.dart';
import 'chess_logic.dart';

class ChessScreen extends StatefulWidget {
  const ChessScreen({super.key});

  @override
  State<ChessScreen> createState() => _ChessScreenState();
}

class _ChessScreenState extends State<ChessScreen> {
  final ChessLogic _logic = ChessLogic();
  int? _selectedIndex;
  List<Move> _validMovesForSelected = [];
  bool _isAIsyncing = false;

  @override
  void initState() {
    super.initState();
    _logic.initBoard();
  }

  void _handleSquareTap(int index) async {
    if (_logic.isGameOver || _isAIsyncing) return;

    setState(() {
      // If tapped on a valid move destination securely highlighted
      Move? matchedMove;
      for (var m in _validMovesForSelected) {
        if (m.to == index) {
          matchedMove = m;
          break;
        }
      }

      if (matchedMove != null) {
        // Execute Move
        _logic.makeMove(matchedMove);
        _selectedIndex = null;
        _validMovesForSelected.clear();

        if (_logic.isGameOver) {
          _showGameOver();
        } else if (_logic.aiEnabled && _logic.turn == _logic.aiColor) {
           _triggerAI();
        }
      } else {
        // Select piece
        if (_logic.board[index] != null && _logic.board[index]!.color == _logic.turn) {
          _selectedIndex = index;
          _validMovesForSelected = _logic.getLegalMoves(_logic.turn).where((m) => m.from == index).toList();
        } else {
          _selectedIndex = null;
          _validMovesForSelected.clear();
        }
      }
    });
  }

  void _triggerAI() async {
    setState(() => _isAIsyncing = true);
    
    // Basic delay for realism, pushing minimax off UI slightly
    await Future.delayed(const Duration(milliseconds: 500));
    
    Move? bestMove = _logic.getBestMove(3); // Depth 3
    
    if (mounted && bestMove != null) {
      setState(() {
        _logic.makeMove(bestMove);
        _isAIsyncing = false;
        if (_logic.isGameOver) {
          _showGameOver();
        }
      });
    } else {
      if (mounted) setState(() => _isAIsyncing = false);
    }
  }

  void _showGameOver() {
    Future.delayed(const Duration(milliseconds: 500), () {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => GameOverDialog(
          title: 'MATCH FINISHED',
          subtitle: _logic.message,
          neonColor: Colors.white,
          onReplay: () {
            setState(() {
              _logic.initBoard();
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('NEON CHESS'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Status Bar
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white24)
                ),
                child: Text(
                  _isAIsyncing ? "AI IS THINKING..." : _logic.message,
                  style: GoogleFonts.orbitron(
                    color: _logic.turn == PieceColor.white ? AppColors.neonCyan : AppColors.neonPink, 
                    fontSize: 18, 
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: _logic.turn == PieceColor.white ? AppColors.neonCyan : AppColors.neonPink, blurRadius: 10)]
                  ),
                ),
              ),
            ),
            
            // Chess Board
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white54, width: 3),
                      boxShadow: [const BoxShadow(color: Colors.white24, blurRadius: 20)]
                    ),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 8,
                      ),
                      itemCount: 64,
                      itemBuilder: (context, index) {
                        return _buildSquare(index);
                      },
                    ),
                  ),
                ),
              ),
            ),
            
            // Toggle AI
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("PLAY VS COMPUTER", style: GoogleFonts.orbitron(color: Colors.white70)),
                  Switch(
                    value: _logic.aiEnabled,
                    activeColor: AppColors.neonCyan,
                    onChanged: (val) {
                      setState(() {
                        _logic.aiEnabled = val;
                        if (val && _logic.turn == _logic.aiColor && !_logic.isGameOver) {
                           _triggerAI();
                        }
                      });
                    },
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSquare(int index) {
    int r = index ~/ 8;
    int c = index % 8;
    bool isLight = (r + c) % 2 == 0;
    
    // Background Color
    Color bgColor = isLight ? const Color(0xFF2C2C2C) : const Color(0xFF151515);

    bool isSelected = _selectedIndex == index;
    bool isMoveDest = _validMovesForSelected.any((m) => m.to == index);

    if (isSelected) {
      bgColor = AppColors.neonGreen.withOpacity(0.5);
    } else if (isMoveDest) {
      bgColor = AppColors.neonBlue.withOpacity(0.4);
    }

    Piece? piece = _logic.board[index];
    
    return GestureDetector(
      onTap: () => _handleSquareTap(index),
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          border: isMoveDest ? Border.all(color: AppColors.neonBlue, width: 2) : null,
        ),
        child: Center(
          child: piece != null ? _buildPieceIcon(piece) : null,
        ),
      ),
    );
  }

  Widget _buildPieceIcon(Piece piece) {
    IconData icon;
    switch(piece.type) {
      case PieceType.pawn: icon = Icons.person; break; // Flutter lacks native chess pieces, using proxy icons
      case PieceType.knight: icon = Icons.bedroom_baby; break; 
      case PieceType.bishop: icon = Icons.change_history; break;
      case PieceType.rook: icon = Icons.account_balance; break;
      case PieceType.queen: icon = Icons.coronavirus; break;
      case PieceType.king: icon = Icons.star; break;
    }
    
    // Unicode chess characters are also an option
    String unicodeStr = "";
    if (piece.color == PieceColor.white) {
       switch(piece.type) {
        case PieceType.king: unicodeStr = "♔"; break;
        case PieceType.queen: unicodeStr = "♕"; break;
        case PieceType.rook: unicodeStr = "♖"; break;
        case PieceType.bishop: unicodeStr = "♗"; break;
        case PieceType.knight: unicodeStr = "♘"; break;
        case PieceType.pawn: unicodeStr = "♙"; break;
       }
    } else {
       switch(piece.type) {
        case PieceType.king: unicodeStr = "♚"; break;
        case PieceType.queen: unicodeStr = "♛"; break;
        case PieceType.rook: unicodeStr = "♜"; break;
        case PieceType.bishop: unicodeStr = "♝"; break;
        case PieceType.knight: unicodeStr = "♞"; break;
        case PieceType.pawn: unicodeStr = "♟"; break;
       }
    }

    Color neonColor = piece.color == PieceColor.white ? AppColors.neonCyan : AppColors.neonPink;

    return Text(
      unicodeStr,
      style: TextStyle(
        fontSize: 36,
        color: neonColor,
        shadows: [Shadow(color: neonColor, blurRadius: 10)]
      ),
    );
  }
}
