import 'dart:math';

enum PieceType { pawn, knight, bishop, rook, queen, king }
enum PieceColor { white, black }

class Piece {
  final PieceType type;
  final PieceColor color;
  bool hasMoved = false;

  Piece(this.type, this.color, {this.hasMoved = false});
  
  Piece copy() => Piece(type, color, hasMoved: hasMoved);
  
  int get value {
    switch(type) {
      case PieceType.pawn: return 10;
      case PieceType.knight: return 30;
      case PieceType.bishop: return 30;
      case PieceType.rook: return 50;
      case PieceType.queen: return 90;
      case PieceType.king: return 900;
    }
  }
}

class Move {
  final int from;
  final int to;
  final Piece? captured;
  final bool isCastling;
  final bool isEnPassant;
  final PieceType? promotion;

  Move(this.from, this.to, {this.captured, this.isCastling = false, this.isEnPassant = false, this.promotion});
}

class ChessLogic {
  List<Piece?> board = List.filled(64, null);
  PieceColor turn = PieceColor.white;
  int? enPassantTarget; // index
  
  bool isGameOver = false;
  String message = "";
  
  bool aiEnabled = true;
  PieceColor aiColor = PieceColor.black;

  void initBoard() {
    board = List.filled(64, null);
    
    // Pawns
    for (int i = 0; i < 8; i++) {
      board[8 + i] = Piece(PieceType.pawn, PieceColor.black);
      board[48 + i] = Piece(PieceType.pawn, PieceColor.white);
    }
    
    // Core Pieces Black
    board[0] = Piece(PieceType.rook, PieceColor.black); board[7] = Piece(PieceType.rook, PieceColor.black);
    board[1] = Piece(PieceType.knight, PieceColor.black); board[6] = Piece(PieceType.knight, PieceColor.black);
    board[2] = Piece(PieceType.bishop, PieceColor.black); board[5] = Piece(PieceType.bishop, PieceColor.black);
    board[3] = Piece(PieceType.queen, PieceColor.black); board[4] = Piece(PieceType.king, PieceColor.black);
    
    // Core Pieces White
    board[56] = Piece(PieceType.rook, PieceColor.white); board[63] = Piece(PieceType.rook, PieceColor.white);
    board[57] = Piece(PieceType.knight, PieceColor.white); board[62] = Piece(PieceType.knight, PieceColor.white);
    board[58] = Piece(PieceType.bishop, PieceColor.white); board[61] = Piece(PieceType.bishop, PieceColor.white);
    board[59] = Piece(PieceType.queen, PieceColor.white); board[60] = Piece(PieceType.king, PieceColor.white);

    turn = PieceColor.white;
    enPassantTarget = null;
    isGameOver = false;
    message = "WHITE'S TURN";
  }

  PieceColor opponent(PieceColor c) => c == PieceColor.white ? PieceColor.black : PieceColor.white;

  List<Move> getLegalMoves(PieceColor color) {
    List<Move> moves = _getAllPseudoLegalMoves(color);
    List<Move> legal = [];
    
    for (var m in moves) {
      if (_isMoveLegal(color, m)) {
        legal.add(m);
      }
    }
    return legal;
  }

  bool _isMoveLegal(PieceColor color, Move move) {
    // Simulate
    Piece? captured = board[move.to];
    Piece? movedPiece = board[move.from];
    Piece? epCaptured;
    
    board[move.to] = board[move.from];
    board[move.from] = null;
    
    if (move.isEnPassant) {
      int epDir = color == PieceColor.white ? 8 : -8;
      epCaptured = board[move.to + epDir];
      board[move.to + epDir] = null; // remove pawn
    }

    bool inCheck = isInCheck(color);
    
    // Revert
    board[move.from] = movedPiece;
    board[move.to] = captured;
    if (move.isEnPassant) {
      int epDir = color == PieceColor.white ? 8 : -8;
      board[move.to + epDir] = epCaptured;
    }
    
    return !inCheck;
  }

  bool isInCheck(PieceColor color) {
    int kingPos = -1;
    for (int i = 0; i < 64; i++) {
        if (board[i]?.type == PieceType.king && board[i]?.color == color) {
            kingPos = i;
            break;
        }
    }
    if (kingPos == -1) return false; // Should not happen

    List<Move> oppMoves = _getAllPseudoLegalMoves(opponent(color), ignoreCastling: true);
    for (var m in oppMoves) {
      if (m.to == kingPos) return true;
    }
    return false;
  }

  List<Move> _getAllPseudoLegalMoves(PieceColor color, {bool ignoreCastling = false}) {
    List<Move> moves = [];
    for (int i = 0; i < 64; i++) {
      if (board[i] != null && board[i]!.color == color) {
        moves.addAll(_getPseudoLegalMovesForPiece(i, ignoreCastling: ignoreCastling));
      }
    }
    return moves;
  }

  List<Move> _getPseudoLegalMovesForPiece(int index, {bool ignoreCastling = false}) {
    List<Move> moves = [];
    Piece piece = board[index]!;
    int r = index ~/ 8;
    int c = index % 8;

    Direction addMoves(int dr, int dc, bool multi) {
      int cr = r + dr;
      int cc = c + dc;
      while (cr >= 0 && cr < 8 && cc >= 0 && cc < 8) {
        int next = cr * 8 + cc;
        if (board[next] == null) {
          moves.add(Move(index, next));
        } else {
          if (board[next]!.color != piece.color) {
            moves.add(Move(index, next, captured: board[next]));
          }
          break; // Blocked
        }
        if (!multi) break;
        cr += dr;
        cc += dc;
      }
      return Direction.none;
    }

    switch (piece.type) {
      case PieceType.pawn:
        int dir = piece.color == PieceColor.white ? -1 : 1;
        int startRow = piece.color == PieceColor.white ? 6 : 1;
        
        // Forward 1
        if (r + dir >= 0 && r + dir < 8 && board[(r + dir) * 8 + c] == null) {
            bool promo = (r + dir == 0 || r + dir == 7);
            moves.add(Move(index, (r + dir) * 8 + c, promotion: promo ? PieceType.queen : null));
            
            // Forward 2
            if (r == startRow && board[(r + 2 * dir) * 8 + c] == null) {
                moves.add(Move(index, (r + 2 * dir) * 8 + c));
            }
        }
        
        // Captures
        for (int dc in [-1, 1]) {
           if (c + dc >= 0 && c + dc < 8 && r + dir >= 0 && r + dir < 8) {
              int target = (r + dir) * 8 + (c + dc);
              if (board[target] != null && board[target]!.color != piece.color) {
                   bool promo = (r + dir == 0 || r + dir == 7);
                   moves.add(Move(index, target, captured: board[target], promotion: promo ? PieceType.queen : null));
              } else if (target == enPassantTarget) {
                   moves.add(Move(index, target, isEnPassant: true));
              }
           }
        }
        break;

      case PieceType.knight:
        List<List<int>> jumps = [[-2,-1],[-2,1],[-1,-2],[-1,2],[1,-2],[1,2],[2,-1],[2,1]];
        for (var j in jumps) addMoves(j[0], j[1], false);
        break;
        
      case PieceType.bishop:
        addMoves(-1, -1, true); addMoves(-1, 1, true); addMoves(1, -1, true); addMoves(1, 1, true);
        break;
        
      case PieceType.rook:
        addMoves(-1, 0, true); addMoves(1, 0, true); addMoves(0, -1, true); addMoves(0, 1, true);
        break;
        
      case PieceType.queen:
        addMoves(-1, -1, true); addMoves(-1, 1, true); addMoves(1, -1, true); addMoves(1, 1, true);
        addMoves(-1, 0, true); addMoves(1, 0, true); addMoves(0, -1, true); addMoves(0, 1, true);
        break;
        
      case PieceType.king:
        addMoves(-1, -1, false); addMoves(-1, 1, false); addMoves(1, -1, false); addMoves(1, 1, false);
        addMoves(-1, 0, false); addMoves(1, 0, false); addMoves(0, -1, false); addMoves(0, 1, false);
        
        // Castling (simplified: ignoring check tests for intermediate squares to save compute)
        if (!ignoreCastling && !piece.hasMoved && !isInCheck(piece.color)) {
           // Kingside
           if (board[index + 1] == null && board[index + 2] == null) {
              if (board[index + 3]?.type == PieceType.rook && board[index + 3]!.hasMoved == false) {
                  moves.add(Move(index, index + 2, isCastling: true));
              }
           }
           // Queenside
           if (board[index - 1] == null && board[index - 2] == null && board[index - 3] == null) {
              if (board[index - 4]?.type == PieceType.rook && board[index - 4]!.hasMoved == false) {
                  moves.add(Move(index, index - 2, isCastling: true));
              }
           }
        }
        break;
    }
    return moves;
  }

  void makeMove(Move move) {
    Piece p = board[move.from]!;
    
    // Handle En Passant Target setting
    if (p.type == PieceType.pawn && (move.from ~/ 8 - move.to ~/ 8).abs() == 2) {
      int dir = p.color == PieceColor.white ? -1 : 1;
      enPassantTarget = move.from + (dir * 8);
    } else {
      enPassantTarget = null;
    }

    // Move Piece
    board[move.to] = p;
    board[move.from] = null;
    p.hasMoved = true;

    // Handle En Passant Capture
    if (move.isEnPassant) {
      int epDir = p.color == PieceColor.white ? 8 : -8;
      board[move.to + epDir] = null;
    }

    // Handle Promotion
    if (move.promotion != null) {
      board[move.to] = Piece(move.promotion!, p.color, hasMoved: true);
    }

    // Handle Castling Rook move
    if (move.isCastling) {
      if (move.to > move.from) { // Kingside
        board[move.to - 1] = board[move.to + 1];
        board[move.to + 1] = null;
      } else { // Queenside
        board[move.to + 1] = board[move.to - 2];
        board[move.to - 2] = null;
      }
    }

    turn = opponent(turn);
    checkGameState();
  }

  void checkGameState() {
    List<Move> legalMoves = getLegalMoves(turn);
    if (legalMoves.isEmpty) {
      isGameOver = true;
      if (isInCheck(turn)) {
        message = "CHECKMATE! ${opponent(turn).name.toUpperCase()} WINS!";
      } else {
        message = "STALEMATE! DRAW!";
      }
    } else {
      if (isInCheck(turn)) {
        message = "${turn.name.toUpperCase()} IS IN CHECK!";
      } else {
        message = "${turn.name.toUpperCase()}'S TURN";
      }
    }
  }

  // --- MINIMAX AI ---
  int evaluateBoard() {
    int score = 0;
    for (int i = 0; i < 64; i++) {
        if (board[i] != null) {
            int val = board[i]!.value;
            // Central control bonus
            int r = i ~/ 8;
            int c = i % 8;
            if (r >= 3 && r <= 4 && c >= 3 && c <= 4) val += 2;
            
            if (board[i]!.color == PieceColor.white) score += val;
            else score -= val;
        }
    }
    return score;
  }

  Move? getBestMove(int depth) {
    List<Move> moves = getLegalMoves(turn);
    if (moves.isEmpty) return null;

    Move? bestMove;
    int bestValue = turn == PieceColor.white ? -99999 : 99999;

    for (var m in moves) {
        // Simple forward simulation manually
        List<Piece?> boardCopy = board.map((p) => p?.copy()).toList();
        int? epBackup = enPassantTarget;
        PieceColor turnBackup = turn;

        makeMove(m);
        int value = _minimax(depth - 1, turnBackup == PieceColor.white ? -99999 : 99999, turnBackup == PieceColor.white ? 99999 : -99999, turn == PieceColor.white);
        
        // Restore
        board = boardCopy;
        enPassantTarget = epBackup;
        turn = turnBackup;

        if (turn == PieceColor.white) {
            if (value > bestValue) {
                bestValue = value;
                bestMove = m;
            }
        } else {
            if (value < bestValue) {
                bestValue = value;
                bestMove = m;
            }
        }
    }
    
    // Fallback if minimax tie
    if (bestMove == null) {
        return moves[Random().nextInt(moves.length)];
    }
    return bestMove;
  }

  int _minimax(int depth, int alpha, int beta, bool isMaximizingPlayer) {
    if (depth == 0 || isGameOver) {
        return evaluateBoard();
    }

    List<Move> moves = getLegalMoves(turn);
    if (moves.isEmpty) return evaluateBoard();

    if (isMaximizingPlayer) {
        int bestVal = -99999;
        for (var m in moves) {
            List<Piece?> boardCopy = board.map((p) => p?.copy()).toList();
            int? epBackup = enPassantTarget;
            PieceColor turnBackup = turn;

            makeMove(m);
            int val = _minimax(depth - 1, alpha, beta, false);
            
            board = boardCopy;
            enPassantTarget = epBackup;
            turn = turnBackup;

            bestVal = max(bestVal, val);
            alpha = max(alpha, bestVal);
            if (beta <= alpha) break;
        }
        return bestVal;
    } else {
        int bestVal = 99999;
        for (var m in moves) {
            List<Piece?> boardCopy = board.map((p) => p?.copy()).toList();
            int? epBackup = enPassantTarget;
            PieceColor turnBackup = turn;

            makeMove(m);
            int val = _minimax(depth - 1, alpha, beta, true);

            board = boardCopy;
            enPassantTarget = epBackup;
            turn = turnBackup;

            bestVal = min(bestVal, val);
            beta = min(beta, bestVal);
            if (beta <= alpha) break;
        }
        return bestVal;
    }
  }
}

enum Direction { none }
