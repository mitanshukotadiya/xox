import 'dart:math';
import 'package:flutter/material.dart';
import '../air_hockey/air_hockey_physics.dart'; // Reuse Vector2D

enum CoinType { black, white, queen, striker }

class CarromCoin {
  int id;
  Vector2D pos;
  Vector2D vel;
  double radius;
  CoinType type;
  Color color;
  bool isPocketed = false;

  CarromCoin({
    required this.id,
    required this.pos,
    required this.radius,
    required this.type,
    required this.color,
    Vector2D? vel,
  }) : vel = vel ?? Vector2D(0, 0);
}

class CarromPhysics {
  Size boardSize = Size.zero;
  List<CarromCoin> coins = [];
  
  double pocketRadius = 30;
  double coinRadius = 12;
  double strikerRadius = 18;
  
  // Striker State
  bool isPlacingStriker = true;
  bool isAiming = false;
  double aimAngle = 0;
  double aimPower = 0; // 0 to 1
  
  int currentPlayer = 1;
  int scoreP1 = 0; // White
  int scoreP2 = 0; // Black
  bool queenPocketed = false;
  bool isGameOver = false;
  
  String message = "PLAYER 1: PLACE STRIKER";
  bool coinsMoving = false;
  bool foulCommitted = false;
  bool coinPocketedThisTurn = false;

  void initBoard(Size size) {
    boardSize = size;
    // Scale radii based on board size (perfect square)
    double bSize = min(size.width, size.height);
    coinRadius = bSize * 0.03;
    strikerRadius = bSize * 0.045;
    pocketRadius = bSize * 0.07;
    
    _arrangeBoard();
    currentPlayer = 1;
    scoreP1 = 0;
    scoreP2 = 0;
    queenPocketed = false;
    isGameOver = false;
    _startTurn();
  }

  void _arrangeBoard() {
    coins.clear();
    Vector2D center = Vector2D(boardSize.width / 2, boardSize.height / 2);
    
    // Queen
    coins.add(CarromCoin(id: 0, pos: center, radius: coinRadius, type: CoinType.queen, color: Colors.pinkAccent));
    
    // Arrange 6 inner coins (alternating White and Black)
    int cid = 1;
    double dist1 = coinRadius * 2.1;
    for (int i = 0; i < 6; i++) {
        double angle = i * (pi / 3);
        Vector2D p = center + Vector2D(cos(angle), sin(angle)) * dist1;
        CoinType type = (i % 2 == 0) ? CoinType.white : CoinType.black;
        Color color = (type == CoinType.white) ? Colors.white : Colors.black87;
        coins.add(CarromCoin(id: cid++, pos: p, radius: coinRadius, type: type, color: color));
    }

    // Arrange 12 outer coins
    double dist2 = coinRadius * 4.2;
    for (int i = 0; i < 12; i++) {
        double angle = i * (pi / 6) + (pi / 12);
        // Pattern: 2 White, 2 Black alternating roughly
        CoinType type = ((i ~/ 2) % 2 == 0) ? CoinType.black : CoinType.white;
        Color color = (type == CoinType.white) ? Colors.white : Colors.black87;
        Vector2D p = center + Vector2D(cos(angle), sin(angle)) * dist2;
        coins.add(CarromCoin(id: cid++, pos: p, radius: coinRadius, type: type, color: color));
    }

    // Striker (Starts off board until placed)
    coins.add(CarromCoin(id: 99, pos: Vector2D(-100, -100), radius: strikerRadius, type: CoinType.striker, color: Colors.cyanAccent));
  }

  void _startTurn() {
    CarromCoin striker = coins.last;
    striker.vel = Vector2D(0, 0);
    striker.isPocketed = false;
    
    // Baseline position based on player
    double padding = boardSize.height * 0.15;
    double startY = (currentPlayer == 1) ? boardSize.height - padding : padding;
    striker.pos = Vector2D(boardSize.width / 2, startY);
    
    isPlacingStriker = true;
    foulCommitted = false;
    coinPocketedThisTurn = false;
    message = "PLAYER $currentPlayer: PLACE STRIKER";
  }

  void update(double dt) {
    if (boardSize == Size.zero || isGameOver || isPlacingStriker || isAiming) return;

    bool anyMoving = false;

    // Apply physics
    for (var coin in coins) {
      if (coin.isPocketed) continue;

      if (coin.vel.length > 5) {
        anyMoving = true;
        coin.vel = coin.vel * 0.985; // Friction
        coin.pos = coin.pos + (coin.vel * dt);
        
        _checkWallCollision(coin);
        _checkPockets(coin);
      } else {
        coin.vel = Vector2D(0, 0);
      }
    }

    _handleCollisions();

    // Turn logic after all stops moving
    if (coinsMoving && !anyMoving) {
      _resolveTurnCompletion();
    }
    
    coinsMoving = anyMoving;
  }

  void _checkWallCollision(CarromCoin coin) {
    // Carrom board uses inner edge, so we assume frame padding represents the edge
    double frame = boardSize.width * 0.05; 
    double left = frame;
    double right = boardSize.width - frame;
    double top = frame;
    double bottom = boardSize.height - frame;

    if (coin.pos.x - coin.radius < left) {
      coin.pos.x = left + coin.radius;
      coin.vel.x *= -0.7; // Board bounce
    } else if (coin.pos.x + coin.radius > right) {
      coin.pos.x = right - coin.radius;
      coin.vel.x *= -0.7;
    }

    if (coin.pos.y - coin.radius < top) {
      coin.pos.y = top + coin.radius;
      coin.vel.y *= -0.7;
    } else if (coin.pos.y + coin.radius > bottom) {
      coin.pos.y = bottom - coin.radius;
      coin.vel.y *= -0.7;
    }
  }

  void _checkPockets(CarromCoin coin) {
    double frame = boardSize.width * 0.05;
    List<Vector2D> pockets = [
      Vector2D(frame + pocketRadius*0.5, frame + pocketRadius*0.5), 
      Vector2D(boardSize.width - frame - pocketRadius*0.5, frame + pocketRadius*0.5), 
      Vector2D(frame + pocketRadius*0.5, boardSize.height - frame - pocketRadius*0.5), 
      Vector2D(boardSize.width - frame - pocketRadius*0.5, boardSize.height - frame - pocketRadius*0.5)
    ];

    for (var p in pockets) {
      if ((coin.pos - p).length < pocketRadius) {
        coin.isPocketed = true;
        coin.vel = Vector2D(0, 0);
        
        if (coin.type == CoinType.striker) {
          foulCommitted = true;
        } else if (coin.type == CoinType.white) {
          scoreP1++;
          if (currentPlayer == 1) coinPocketedThisTurn = true;
        } else if (coin.type == CoinType.black) {
          scoreP2++;
          if (currentPlayer == 2) coinPocketedThisTurn = true;
        } else if (coin.type == CoinType.queen) {
          queenPocketed = true;
          coinPocketedThisTurn = true;
        }
        break;
      }
    }
  }

  void _handleCollisions() {
    for (int i = 0; i < coins.length; i++) {
        if (coins[i].isPocketed) continue;

        for (int j = i + 1; j < coins.length; j++) {
            if (coins[j].isPocketed) continue;

            CarromCoin c1 = coins[i];
            CarromCoin c2 = coins[j];

            Vector2D delta = c1.pos - c2.pos;
            double dist = delta.length;
            double minDist = c1.radius + c2.radius;

            if (dist < minDist && dist > 0) {
                double penetration = minDist - dist;
                Vector2D normal = delta.normalized;
                
                // M1/M2 mass simulation. Striker is heavier.
                double m1 = c1.type == CoinType.striker ? 1.5 : 1.0;
                double m2 = c2.type == CoinType.striker ? 1.5 : 1.0;
                double totalM = m1 + m2;
                
                c1.pos = c1.pos + (normal * (penetration * (m2 / totalM)));
                c2.pos = c2.pos - (normal * (penetration * (m1 / totalM)));

                Vector2D relVel = c1.vel - c2.vel;
                double speed = relVel.dot(normal);

                if (speed < 0) {
                    double restitution = 0.85; 
                    double jImpulse = -(1 + restitution) * speed / (1/m1 + 1/m2);
                    
                    Vector2D impulse = normal * jImpulse;
                    c1.vel = c1.vel + (impulse * (1/m1));
                    c2.vel = c2.vel - (impulse * (1/m2));
                }
            }
        }
    }
  }

  void slideStriker(double dx) {
    if (!isPlacingStriker) return;
    CarromCoin striker = coins.last;
    
    // Restrict to baseline range
    double minX = boardSize.width * 0.25;
    double maxX = boardSize.width * 0.75;
    striker.pos.x = (striker.pos.x + dx).clamp(minX, maxX);
  }

  void startAiming(Offset touchPos) {
    if (!isPlacingStriker) return;
    isAiming = true;
    _updateAimAngle(touchPos);
  }

  void _updateAimAngle(Offset touchPos) {
    CarromCoin striker = coins.last;
    Vector2D tPos = Vector2D(touchPos.dx, touchPos.dy);
    Vector2D dir = tPos - striker.pos;
    aimAngle = atan2(dir.y, dir.x);
    
    double maxLen = 150;
    aimPower = (dir.length / maxLen).clamp(0.0, 1.0);
  }

  void updateAim(Offset touchPos) {
    if (!isAiming) return;
    _updateAimAngle(touchPos);
  }

  void shoot() {
    if (!isAiming) return;
    
    CarromCoin striker = coins.last;
    double maxForce = 2200;
    
    // Shoot opposite to pull-back
    Vector2D impulse = Vector2D(-cos(aimAngle), -sin(aimAngle)) * (aimPower * maxForce);
    striker.vel = impulse;
    
    isPlacingStriker = false;
    isAiming = false;
    coinsMoving = true;
    message = "";
  }

  void _resolveTurnCompletion() {
    // Check win conditions
    if (scoreP1 >= 9 && queenPocketed) {
      isGameOver = true;
      message = "PLAYER 1 WINS!";
      return;
    } else if (scoreP2 >= 9 && queenPocketed) {
      isGameOver = true;
      message = "PLAYER 2 WINS!";
      return;
    }

    if (foulCommitted) {
      message = "FOUL!";
      // Turn always changes on foul
      currentPlayer = (currentPlayer == 1) ? 2 : 1;
    } else if (coinPocketedThisTurn) {
      // Keep turn
      message = "GOOD SHOT! P$currentPlayer GOES AGAIN";
    } else {
      // Change turn
      currentPlayer = (currentPlayer == 1) ? 2 : 1;
    }

    Future.delayed(const Duration(seconds: 1), () {
      if (!isGameOver) _startTurn();
    });
  }
}
