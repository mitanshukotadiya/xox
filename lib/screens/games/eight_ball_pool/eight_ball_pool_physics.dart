import 'dart:math';
import 'package:flutter/material.dart';
import '../air_hockey/air_hockey_physics.dart'; // Reuse Vector2D

enum BallType { cue, solid, stripe, eightBall }

class PoolBall {
  int id;
  Vector2D pos;
  Vector2D vel;
  double radius;
  BallType type;
  Color color;
  bool isPocketed = false;

  PoolBall({
    required this.id,
    required this.pos,
    required this.radius,
    required this.type,
    required this.color,
    Vector2D? vel,
  }) : vel = vel ?? Vector2D(0, 0);
}

class PoolPhysics {
  Size boardSize = Size.zero;
  List<PoolBall> balls = [];
  double pocketRadius = 25;
  double ballRadius = 12;

  // Cue Stick state
  double cueAngle = 0;
  double cuePower = 0; // 0 to 1
  bool isAiming = false;

  // Game rules
  int currentPlayer = 1;
  bool isGameOver = false;
  String message = "PLAYER 1 TURN";
  
  bool ballsMoving = false;
  bool cueBallPocketed = false;

  void initBoard(Size size) {
    boardSize = size;
    // Calculate adaptive radii relative to screen
    ballRadius = size.width * 0.035;
    pocketRadius = ballRadius * 1.8;
    
    _rackBalls();
    currentPlayer = 1;
    isGameOver = false;
    message = "PLAYER 1 - BREAK";
  }

  void _rackBalls() {
    balls.clear();
    cueAngle = 0;
    cuePower = 0;
    isAiming = false;
    cueBallPocketed = false;

    // Place Cue Ball
    Vector2D headSpot = Vector2D(boardSize.width / 2, boardSize.height * 0.75);
    balls.add(PoolBall(id: 0, pos: headSpot, radius: ballRadius, type: BallType.cue, color: Colors.white));

    // Place Rack (Triangle)
    Vector2D footSpot = Vector2D(boardSize.width / 2, boardSize.height * 0.25);
    List<Color> rackColors = [
      Colors.yellow, Colors.blue, Colors.red, Colors.purple, Colors.orange,
      Colors.green, Colors.brown, Colors.black, Colors.yellow, Colors.blue,
      Colors.red, Colors.purple, Colors.orange, Colors.green, Colors.brown
    ];
    List<BallType> rackTypes = [
      BallType.solid, BallType.solid, BallType.solid, BallType.solid, BallType.solid,
      BallType.solid, BallType.solid, BallType.eightBall, BallType.stripe, BallType.stripe,
      BallType.stripe, BallType.stripe, BallType.stripe, BallType.stripe, BallType.stripe
    ];
    
    // Shuffle all except 8-ball (index 7)
    // For simplicity, just use hardcoded arrangement with 8-ball in center
    
    int idx = 1;
    double dy = -ballRadius * sqrt(3) * 1.05; // Tightness
    double dx = ballRadius * 1.05;
    int colorIdx = 0;

    for (int row = 0; row < 5; row++) {
      for (int col = 0; col <= row; col++) {
        double px = footSpot.x + (col * dx * 2) - (row * dx);
        double py = footSpot.y + (row * dy);
        
        BallType type = rackTypes[colorIdx];
        Color color = rackColors[colorIdx];
        if (row == 2 && col == 1) {
          type = BallType.eightBall;
          color = Colors.black;
        }

        balls.add(PoolBall(id: idx++, pos: Vector2D(px, py), radius: ballRadius, type: type, color: color));
        colorIdx++;
      }
    }
  }

  void update(double dt) {
    if (boardSize == Size.zero || isGameOver) return;

    bool anyMovingThisFrame = false;

    for (var ball in balls) {
      if (ball.isPocketed) continue;

      if (ball.vel.length > 5) {
        anyMovingThisFrame = true;
        // Friction
        ball.vel = ball.vel * 0.98;
        ball.pos = ball.pos + (ball.vel * dt);
        
        _checkWallCollision(ball);
        _checkPockets(ball);
      } else {
        ball.vel = Vector2D(0, 0);
      }
    }

    _handleBallCollisions();

    if (ballsMoving && !anyMovingThisFrame) {
      _resolveTurnCompletion();
    }
    
    ballsMoving = anyMovingThisFrame;
  }

  void _checkWallCollision(PoolBall ball) {
    // Left/Right
    if (ball.pos.x - ball.radius < 0) {
      ball.pos.x = ball.radius;
      ball.vel.x *= -0.8; // wall restitution
    } else if (ball.pos.x + ball.radius > boardSize.width) {
      ball.pos.x = boardSize.width - ball.radius;
      ball.vel.x *= -0.8;
    }

    // Top/Bottom
    if (ball.pos.y - ball.radius < 0) {
      ball.pos.y = ball.radius;
      ball.vel.y *= -0.8;
    } else if (ball.pos.y + ball.radius > boardSize.height) {
      ball.pos.y = boardSize.height - ball.radius;
      ball.vel.y *= -0.8;
    }
  }

  void _checkPockets(PoolBall ball) {
    List<Vector2D> pockets = [
      Vector2D(0, 0), Vector2D(boardSize.width / 2, 0), Vector2D(boardSize.width, 0),
      Vector2D(0, boardSize.height), Vector2D(boardSize.width / 2, boardSize.height), Vector2D(boardSize.width, boardSize.height)
    ];

    for (var p in pockets) {
      if ((ball.pos - p).length < pocketRadius) {
        ball.isPocketed = true;
        ball.vel = Vector2D(0, 0);
        
        if (ball.type == BallType.cue) {
          cueBallPocketed = true;
        } else if (ball.type == BallType.eightBall) {
          // If 8-ball is potted, game logic handles win/loss
        }
        break;
      }
    }
  }

  void _handleBallCollisions() {
    for (int i = 0; i < balls.length; i++) {
        if (balls[i].isPocketed) continue;

        for (int j = i + 1; j < balls.length; j++) {
            if (balls[j].isPocketed) continue;

            PoolBall b1 = balls[i];
            PoolBall b2 = balls[j];

            Vector2D delta = b1.pos - b2.pos;
            double dist = delta.length;
            double minDist = b1.radius + b2.radius;

            if (dist < minDist && dist > 0) {
                // Positional correction (prevent sticking)
                double penetration = minDist - dist;
                Vector2D normal = delta.normalized;
                
                b1.pos = b1.pos + (normal * (penetration / 2));
                b2.pos = b2.pos - (normal * (penetration / 2));

                // Velocity reflection 
                Vector2D relVel = b1.vel - b2.vel;
                double speed = relVel.dot(normal);

                if (speed < 0) {
                    double restitution = 0.95; // Pool balls are highly bouncy
                    double jImpulse = -(1 + restitution) * speed / 2; // m1=1, m2=1 -> 1/m = 2
                    
                    Vector2D impulse = normal * jImpulse;
                    b1.vel = b1.vel + impulse;
                    b2.vel = b2.vel - impulse;
                }
            }
        }
    }
  }

  void updateAim(Offset touchPos) {
    if (ballsMoving || isGameOver) return;
    
    PoolBall cueBall = balls[0];
    if (cueBall.isPocketed) return; // Handle scratch

    Vector2D tPos = Vector2D(touchPos.dx, touchPos.dy);
    Vector2D dir = tPos - cueBall.pos;
    cueAngle = atan2(dir.y, dir.x);
    isAiming = true;
    
    // Calculate power based on distance
    double maxLen = 250;
    cuePower = (dir.length / maxLen).clamp(0.0, 1.0);
  }

  void shoot() {
    if (ballsMoving || isGameOver || cueBallPocketed) return;

    PoolBall cueBall = balls[0];
    double maxForce = 2500;
    
    // Shoot opposite to aim line (pull-back style)
    Vector2D impulse = Vector2D(-cos(cueAngle), -sin(cueAngle)) * (cuePower * maxForce);
    cueBall.vel = impulse;
    
    isAiming = false;
    ballsMoving = true;
  }

  void _resolveTurnCompletion() {
    // Basic turn handling
    if (cueBallPocketed) {
      message = "PLAYER ${currentPlayer == 1 ? 2 : 1} - BALL IN HAND";
      // Reset cue ball
      balls[0].isPocketed = false;
      balls[0].pos = Vector2D(boardSize.width / 2, boardSize.height * 0.75); // Head string
      balls[0].vel = Vector2D(0, 0);
      cueBallPocketed = false;
      currentPlayer = currentPlayer == 1 ? 2 : 1;
    } else {
      // Toggle player for simplicity
      currentPlayer = currentPlayer == 1 ? 2 : 1;
      message = "PLAYER $currentPlayer TURN";
    }

    // Check 8-ball
    var eightBall = balls.firstWhere((b) => b.type == BallType.eightBall);
    if (eightBall.isPocketed) {
      isGameOver = true;
      message = "PLAYER ${currentPlayer == 1 ? 2 : 1} WINS!"; 
      // Simplified: current player actually loses if they potted it early, but we swap turn before check.
      // So if prev player potted it, currentPlayer is now next player => prev player wins (simplification).
    }
  }
}
