import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/game_over_dialog.dart';
import 'tic_tac_toe_logic.dart';

class TicTacToeScreen extends StatefulWidget {
  final int gridSize;
  final GameMode mode;
  final AIDifficulty difficulty;

  const TicTacToeScreen({
    super.key,
    required this.gridSize,
    required this.mode,
    required this.difficulty,
  });

  @override
  State<TicTacToeScreen> createState() => _TicTacToeScreenState();
}

class _TicTacToeScreenState extends State<TicTacToeScreen> {
  late TicTacToeLogic _logic;

  @override
  void initState() {
    super.initState();
    _logic = TicTacToeLogic(
      gridSize: widget.gridSize,
      mode: widget.mode,
      difficulty: widget.difficulty,
    );
  }

  void _handleTap(int index) async {
    if (_logic.board[index] != Player.none || _logic.winner != Player.none || _logic.isDraw) return;
    
    // Player Move
    setState(() {
      bool aiGoesNext = _logic.makeMove(index);
      
      _checkGameEnd();
      
      if (aiGoesNext && _logic.winner == Player.none && !_logic.isDraw) {
        // Simple delay for AI
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            setState(() {
              _logic.playAI();
              _checkGameEnd();
            });
          }
        });
      }
    });
  }

  void _checkGameEnd() {
    if (_logic.winner != Player.none || _logic.isDraw) {
      String title = _logic.isDraw ? "IT's A DRAW!" : "${_logic.winner == Player.x ? 'PLAYER X' : (widget.mode == GameMode.singlePlayer ? 'AI O' : 'PLAYER O')} WINS!";
      
      Color titleColor = _logic.isDraw ? Colors.grey : (_logic.winner == Player.x ? AppColors.neonCyan : AppColors.neonPink);

      Future.delayed(const Duration(milliseconds: 600), () {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => GameOverDialog(
            title: title,
            subtitle: "X: ${_logic.scoreX}  -  O: ${_logic.scoreO}",
            neonColor: titleColor,
            onReplay: () {
              setState(() => _logic.restartGame());
            },
            onHome: () {
              Navigator.pop(context); // Go back to menu
            },
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('TIC TAC TOE - ${widget.gridSize}x${widget.gridSize}'),
        centerTitle: true,
      ),
      body: AnimatedBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildScoreBoard(),
              const SizedBox(height: 20),
              _buildTurnIndicator(),
              const Spacer(),
              _buildGrid(),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScoreBoard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildScore('PLAYER X', _logic.scoreX, AppColors.neonCyan),
          _buildScore(widget.mode == GameMode.singlePlayer ? 'AI O' : 'PLAYER O', _logic.scoreO, AppColors.neonPink),
        ],
      ),
    );
  }

  Widget _buildScore(String label, int score, Color neonColor) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.orbitron(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          score.toString(),
          style: GoogleFonts.orbitron(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            shadows: [Shadow(color: neonColor, blurRadius: 10)],
          ),
        ),
      ],
    );
  }

  Widget _buildTurnIndicator() {
    String turnText = _logic.currentPlayer == Player.x ? "X's TURN" : "O's TURN";
    Color turnColor = _logic.currentPlayer == Player.x ? AppColors.neonCyan : AppColors.neonPink;
    
    if (_logic.winner != Player.none || _logic.isDraw) {
      turnText = "GAME OVER";
      turnColor = Colors.white;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: turnColor.withOpacity(0.5)),
      ),
      child: Text(
        turnText,
        style: GoogleFonts.orbitron(
          color: turnColor,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          shadows: [Shadow(color: turnColor, blurRadius: 8)],
        ),
      ),
    );
  }

  Widget _buildGrid() {
    double spacing = widget.gridSize > 6 ? 2.0 : 5.0;
    
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        margin: const EdgeInsets.all(20),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: widget.gridSize,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
          ),
          itemCount: widget.gridSize * widget.gridSize,
          itemBuilder: (context, index) {
            bool isWinningPiece = _logic.winningLine?.indices.contains(index) ?? false;
            return GestureDetector(
              onTap: () => _handleTap(index),
              child: _buildGridCell(index, isWinningPiece),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGridCell(int index, bool isWinningPiece) {
    Player player = _logic.board[index];
    Color cellBackground = Colors.black.withOpacity(0.3);
    
    if (isWinningPiece) {
      Color winColor = player == Player.x ? AppColors.neonCyan : AppColors.neonPink;
      cellBackground = winColor.withOpacity(0.4);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: cellBackground,
        borderRadius: BorderRadius.circular(widget.gridSize > 6 ? 4 : 8),
        border: Border.all(
          color: isWinningPiece 
              ? (player == Player.x ? AppColors.neonCyan : AppColors.neonPink)
              : Colors.blueGrey.withOpacity(0.3),
          width: isWinningPiece ? 3 : 1,
        ),
        boxShadow: isWinningPiece
            ? [BoxShadow(color: player == Player.x ? AppColors.neonCyan : AppColors.neonPink, blurRadius: 15)]
            : [],
      ),
      child: Center(
        child: player == Player.none
            ? null
            : Text(
                player == Player.x ? 'X' : 'O',
                style: GoogleFonts.orbitron(
                  fontSize: widget.gridSize == 3 ? 60 : (widget.gridSize == 6 ? 30 : 20),
                  color: player == Player.x ? AppColors.neonCyan : AppColors.neonPink,
                  shadows: [
                    Shadow(
                      color: player == Player.x ? AppColors.neonCyan : AppColors.neonPink,
                      blurRadius: isWinningPiece ? 20 : 10,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
