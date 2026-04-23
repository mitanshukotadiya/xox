import 'dart:math';

enum GameMode { singlePlayer, twoPlayer }
enum AIDifficulty { easy, medium, hard }
enum Player { none, x, o }

class WinningLine {
  final List<int> indices;
  WinningLine(this.indices);
}

class TicTacToeLogic {
  final int gridSize;
  final GameMode mode;
  final AIDifficulty difficulty;
  
  late List<Player> board;
  Player currentPlayer = Player.x;
  int winCondition = 3;
  
  Player winner = Player.none;
  WinningLine? winningLine;
  bool isDraw = false;
  
  int scoreX = 0;
  int scoreO = 0;
  
  // AI is always Player 'o'
  
  TicTacToeLogic({
    required this.gridSize,
    required this.mode,
    required this.difficulty,
  }) {
    _initBoard();
    if (gridSize == 3) winCondition = 3;
    else if (gridSize == 6) winCondition = 4;
    else if (gridSize == 9) winCondition = 5;
    else if (gridSize == 11) winCondition = 5;
  }
  
  void _initBoard() {
    board = List.filled(gridSize * gridSize, Player.none);
    currentPlayer = Player.x;
    winner = Player.none;
    winningLine = null;
    isDraw = false;
  }
  
  void restartGame() {
    _initBoard();
  }
  
  bool makeMove(int index) {
    if (winner != Player.none || isDraw || board[index] != Player.none) return false;
    
    board[index] = currentPlayer;
    _checkWinOrDraw(index);
    
    if (winner == Player.none && !isDraw) {
      currentPlayer = currentPlayer == Player.x ? Player.o : Player.x;
      
      // If Single Player and it's AI's turn
      if (mode == GameMode.singlePlayer && currentPlayer == Player.o) {
        return true; // Indicates AI needs to move
      }
    }
    return false;
  }
  
  void playAI() {
    if (winner != Player.none || isDraw || currentPlayer != Player.o) return;
    
    int moveIndex = -1;
    switch (difficulty) {
      case AIDifficulty.easy:
        moveIndex = _getRandomMove();
        break;
      case AIDifficulty.medium:
        // 50% chance to make a random move, 50% to make best move
        if (Random().nextBool()) {
          moveIndex = _getBestMove();
        } else {
          moveIndex = _getRandomMove();
        }
        break;
      case AIDifficulty.hard:
        moveIndex = _getBestMove();
        break;
    }
    
    if (moveIndex != -1) {
      board[moveIndex] = Player.o;
      _checkWinOrDraw(moveIndex);
      if (winner == Player.none && !isDraw) {
        currentPlayer = Player.x;
      }
    }
  }
  
  int _getRandomMove() {
    List<int> available = [];
    for (int i = 0; i < board.length; i++) {
      if (board[i] == Player.none) available.add(i);
    }
    if (available.isEmpty) return -1;
    return available[Random().nextInt(available.length)];
  }
  
  int _getBestMove() {
    // For smaller boards, we could use minimax. 
    // For larger boards (6x6+), minimax is too slow without depth limits and alpha-beta.
    // Instead, we will use a heuristic approach to block opponent or win.
    
    // 1. Try to win
    int winMove = _findWinningMove(Player.o);
    if (winMove != -1) return winMove;
    
    // 2. Block opponent
    int blockMove = _findWinningMove(Player.x);
    if (blockMove != -1) return blockMove;
    
    // 3. Take center if available
    int center = (gridSize * gridSize) ~/ 2;
    if (board[center] == Player.none) return center;
    
    // 4. Random available move
    return _getRandomMove();
  }
  
  int _findWinningMove(Player p) {
    for (int i = 0; i < board.length; i++) {
      if (board[i] == Player.none) {
        board[i] = p; // Simulate
        if (_checkWinStateForPlayer(p, i)) {
          board[i] = Player.none; // Revert
          return i;
        }
        board[i] = Player.none; // Revert
      }
    }
    return -1;
  }
  
  void _checkWinOrDraw(int index) {
    if (_checkWinStateForPlayer(currentPlayer, index)) {
      winner = currentPlayer;
      if (winner == Player.x) scoreX++;
      if (winner == Player.o) scoreO++;
      return;
    }
    
    if (!board.contains(Player.none)) {
      isDraw = true;
    }
  }

  bool _checkWinStateForPlayer(Player p, int lastMoveIndex) {
    int r = lastMoveIndex ~/ gridSize;
    int c = lastMoveIndex % gridSize;

    // Directions: Horizontal, Vertical, Diagonal 1, Diagonal 2
    List<List<int>> dirs = [
      [0, 1], [1, 0], [1, 1], [1, -1]
    ];

    for (var dir in dirs) {
      int count = 1;
      List<int> line = [lastMoveIndex];
      
      // Go forward
      int currR = r + dir[0];
      int currC = c + dir[1];
      while (currR >= 0 && currR < gridSize && currC >= 0 && currC < gridSize) {
        int idx = currR * gridSize + currC;
        if (board[idx] == p) {
          count++;
          line.add(idx);
          currR += dir[0];
          currC += dir[1];
        } else {
          break;
        }
      }
      
      // Go backward
      currR = r - dir[0];
      currC = c - dir[1];
      while (currR >= 0 && currR < gridSize && currC >= 0 && currC < gridSize) {
        int idx = currR * gridSize + currC;
        if (board[idx] == p) {
          count++;
          line.add(idx);
          currR -= dir[0];
          currC -= dir[1];
        } else {
          break;
        }
      }
      
      if (count >= winCondition) {
        // If checking for actual game state (not simulation)
        if (lastMoveIndex == -1 || board[lastMoveIndex] == p) { // Simplistic check if we are simulating
            winningLine = WinningLine(line);
        }
        return true;
      }
    }
    return false;
  }
}
