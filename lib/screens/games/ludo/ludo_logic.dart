import 'dart:math';

enum LudoPlayerColor { red, green, yellow, blue }

class LudoToken {
  int id; // 0 to 3 for a player
  LudoPlayerColor color;
  bool isAtBase = true;
  bool isCompleted = false;
  int position = -1; // 0-51 for main track, 0-4 for home stretch

  LudoToken(this.id, this.color);
}

class LudoPlayer {
  LudoPlayerColor color;
  bool isAI;
  int startIndex;
  List<LudoToken> tokens;

  LudoPlayer(this.color, this.isAI, this.startIndex)
      : tokens = List.generate(4, (i) => LudoToken(i, color));

  bool get hasWon => tokens.every((t) => t.isCompleted);
}

class LudoLogic {
  List<LudoPlayer> players = [];
  int currentPlayerIndex = 0;
  
  int currentDiceValue = 1;
  bool hasRolled = false;
  bool canRoll = true;
  
  bool isGameOver = false;
  LudoPlayerColor? winner;
  
  final List<int> safeSquares = [0, 8, 13, 21, 26, 34, 39, 47];
  
  void init(bool playWithAI, int totalPlayers) {
    // totalPlayers = 2 or 4. If 2: Red vs Yellow. If 4: Red vs Green vs Yellow vs Blue
    players.clear();
    players.add(LudoPlayer(LudoPlayerColor.red, false, 0));
    
    if (totalPlayers == 2) {
      players.add(LudoPlayer(LudoPlayerColor.yellow, playWithAI, 26)); // Opposite
    } else {
      players.add(LudoPlayer(LudoPlayerColor.green, playWithAI, 13));
      players.add(LudoPlayer(LudoPlayerColor.yellow, playWithAI, 26));
      players.add(LudoPlayer(LudoPlayerColor.blue, playWithAI, 39));
    }
    
    currentPlayerIndex = 0;
    canRoll = true;
    hasRolled = false;
    isGameOver = false;
  }

  void rollDice() {
    if (!canRoll || isGameOver) return;
    
    currentDiceValue = Random().nextInt(6) + 1;
    hasRolled = true;
    canRoll = false;
    
    // Check if any valid moves exist
    List<LudoToken> validTokens = _getValidTokens(players[currentPlayerIndex], currentDiceValue);
    
    if (validTokens.isEmpty) {
      _nextTurn();
    } else {
       // If AI, make move automatically (delayed by UI ideally, but we handle it here or in screen)
    }
  }

  List<LudoToken> _getValidTokens(LudoPlayer player, int dice) {
    List<LudoToken> valid = [];
    for (var token in player.tokens) {
      if (token.isCompleted) continue;
      
      if (token.isAtBase) {
        if (dice == 6) valid.add(token);
      } else {
        // Main track check
        if (token.position < 100) { 
           // Check if it overshoots home entry
           int stepsFromStart = (token.position - player.startIndex) % 52;
           if (stepsFromStart < 0) stepsFromStart += 52;
           
           if (stepsFromStart + dice > 50) {
             // Entering home stretch
             int stretchPos = (stepsFromStart + dice) - 51; 
             if (stretchPos <= 5) valid.add(token);
           } else {
             valid.add(token);
           }
        } else {
          // In home stretch (position is 100 to 104)
          int pos = token.position - 100;
          if (pos + dice <= 5) valid.add(token);
        }
      }
    }
    return valid;
  }

  bool moveToken(LudoToken token) {
    LudoPlayer player = players[currentPlayerIndex];
    if (!hasRolled || token.color != player.color || token.isCompleted) return false;
    
    List<LudoToken> valid = _getValidTokens(player, currentDiceValue);
    if (!valid.contains(token)) return false;

    bool captured = false;

    if (token.isAtBase) {
      token.isAtBase = false;
      token.position = player.startIndex;
    } else {
      if (token.position < 100) {
        int stepsFromStart = (token.position - player.startIndex) % 52;
        if (stepsFromStart < 0) stepsFromStart += 52;
        
        if (stepsFromStart + currentDiceValue > 50) {
          int stretchPos = (stepsFromStart + currentDiceValue) - 51;
          if (stretchPos == 5) {
            token.isCompleted = true;
          } else {
            token.position = 100 + stretchPos;
          }
        } else {
          token.position = (token.position + currentDiceValue) % 52;
          captured = _checkCapture(token);
        }
      } else {
        int pos = token.position - 100;
        if (pos + currentDiceValue == 5) {
          token.isCompleted = true;
        } else {
          token.position = 100 + (pos + currentDiceValue);
        }
      }
    }

    _checkWin();

    if (!isGameOver) {
      if (currentDiceValue == 6 || captured || token.isCompleted) {
        // Player gets another turn
        hasRolled = false;
        canRoll = true;
      } else {
        _nextTurn();
      }
    }
    return true;
  }

  bool _checkCapture(LudoToken movingToken) {
    if (safeSquares.contains(movingToken.position)) return false;
    
    bool captured = false;
    for (var p in players) {
      if (p.color == movingToken.color) continue;
      
      for (var t in p.tokens) {
        if (!t.isAtBase && !t.isCompleted && t.position < 100 && t.position == movingToken.position) {
          t.isAtBase = true;
          t.position = -1;
          captured = true;
        }
      }
    }
    return captured;
  }

  void _nextTurn() {
    currentPlayerIndex = (currentPlayerIndex + 1) % players.length;
    hasRolled = false;
    canRoll = true;
  }

  void _checkWin() {
    if (players[currentPlayerIndex].hasWon) {
      isGameOver = true;
      winner = players[currentPlayerIndex].color;
    }
  }

  // Basic AI logic
  LudoToken? getBestAIMove() {
    LudoPlayer player = players[currentPlayerIndex];
    List<LudoToken> valid = _getValidTokens(player, currentDiceValue);
    if (valid.isEmpty) return null;

    LudoToken bestToken = valid.first;
    int bestScore = -100;

    for (var t in valid) {
      int score = 0;
      if (t.isAtBase && currentDiceValue == 6) {
        score += 300;
      } else if (!t.isAtBase) {
        int nextPos = -1; // Simulated
        
        if (t.position < 100) {
          int stepsFromStart = (t.position - player.startIndex) % 52;
          if (stepsFromStart < 0) stepsFromStart += 52;
          
          if (stepsFromStart + currentDiceValue > 50) {
             int stretchPos = (stepsFromStart + currentDiceValue) - 51;
             if (stretchPos == 5) score += 1000; // Will complete
             else score += 100; // Moving up home stretch
          } else {
             nextPos = (t.position + currentDiceValue) % 52;
             if (safeSquares.contains(nextPos)) score += 200; // Landing on safe
             
             // Check if it captures someone
             for (var p in players) {
                if (p.color == t.color) continue;
                for (var opp in p.tokens) {
                  if (!opp.isAtBase && !opp.isCompleted && opp.position == nextPos && !safeSquares.contains(nextPos)) {
                    score += 500;
                  }
                }
             }
          }
        } else {
          int pos = t.position - 100;
          if (pos + currentDiceValue == 5) score += 1000;
          else score += 50;
        }
      }
      
      if (score > bestScore) {
        bestScore = score;
        bestToken = t;
      }
    }
    
    return bestToken;
  }
}
