import 'dart:math';
import 'package:flutter/material.dart';

class Vector2D {
  double x, y;
  Vector2D(this.x, this.y);

  Vector2D operator +(Vector2D other) => Vector2D(x + other.x, y + other.y);
  Vector2D operator -(Vector2D other) => Vector2D(x - other.x, y - other.y);
  Vector2D operator *(double scalar) => Vector2D(x * scalar, y * scalar);
  
  double dot(Vector2D other) => x * other.x + y * other.y;
  double get length => sqrt(x * x + y * y);
  
  Vector2D get normalized {
    double len = length;
    if (len == 0) return Vector2D(0, 0);
    return Vector2D(x / len, y / len);
  }
}

class AirHockeyPhysics {
  Size boardSize = Size.zero;
  double goalWidth = 0;
  
  // Puck
  Vector2D puckPos = Vector2D(0, 0);
  Vector2D puckVel = Vector2D(0, 0);
  double puckRadius = 15;
  
  // Paddles
  Vector2D topPaddle = Vector2D(0, 0);
  Vector2D bottomPaddle = Vector2D(0, 0);
  Vector2D topPaddleVel = Vector2D(0, 0);
  Vector2D bottomPaddleVel = Vector2D(0, 0);
  double paddleRadius = 30;

  int scoreTop = 0;
  int scoreBottom = 0;
  final int winningScore = 7;
  bool isGameOver = false;

  void initBoard(Size size) {
    boardSize = size;
    goalWidth = size.width * 0.4;
    puckRadius = size.width * 0.04;
    paddleRadius = size.width * 0.08;
    
    resetPositions();
  }

  void resetPositions() {
    puckPos = Vector2D(boardSize.width / 2, boardSize.height / 2);
    puckVel = Vector2D(0, 0);
    
    topPaddle = Vector2D(boardSize.width / 2, boardSize.height * 0.15);
    bottomPaddle = Vector2D(boardSize.width / 2, boardSize.height * 0.85);
    topPaddleVel = Vector2D(0, 0);
    bottomPaddleVel = Vector2D(0, 0);
  }

  void update(double dt) {
    if (isGameOver || boardSize == Size.zero) return;

    // Apply friction to puck
    puckVel = puckVel * 0.99;
    
    // Limit puck speed
    double maxSpeed = 1500;
    if (puckVel.length > maxSpeed) {
      puckVel = puckVel.normalized * maxSpeed;
    }

    // Move puck
    puckPos = puckPos + (puckVel * dt);

    // Wall Collisions
    _handleWallCollisions();

    // Paddle Collisions
    _handlePaddleCollision(topPaddle, topPaddleVel);
    _handlePaddleCollision(bottomPaddle, bottomPaddleVel);

    // Goal Detection
    _checkGoal();
  }

  void _handleWallCollisions() {
    // Left / Right walls
    if (puckPos.x - puckRadius < 0) {
      puckPos.x = puckRadius;
      puckVel.x *= -1;
    } else if (puckPos.x + puckRadius > boardSize.width) {
      puckPos.x = boardSize.width - puckRadius;
      puckVel.x *= -1;
    }

    // Top / Bottom walls & Goals
    bool inGoalX = puckPos.x > (boardSize.width - goalWidth) / 2 && 
                   puckPos.x < (boardSize.width + goalWidth) / 2;

    if (!inGoalX) {
      // Bounce off top
      if (puckPos.y - puckRadius < 0) {
        puckPos.y = puckRadius;
        puckVel.y *= -1;
      }
      // Bounce off bottom
      else if (puckPos.y + puckRadius > boardSize.height) {
        puckPos.y = boardSize.height - puckRadius;
        puckVel.y *= -1;
      }
    }
  }

  void _checkGoal() {
    // Top Goal
    if (puckPos.y < -puckRadius) {
      scoreBottom++;
      _checkWin();
      if (!isGameOver) resetPositions();
    }
    // Bottom Goal
    else if (puckPos.y > boardSize.height + puckRadius) {
      scoreTop++;
      _checkWin();
      if (!isGameOver) resetPositions();
    }
  }

  void _checkWin() {
    if (scoreTop >= winningScore || scoreBottom >= winningScore) {
      isGameOver = true;
    }
  }

  void _handlePaddleCollision(Vector2D paddle, Vector2D paddleVel) {
    Vector2D delta = puckPos - paddle;
    double dist = delta.length;
    double minDist = puckRadius + paddleRadius;

    if (dist < minDist) {
      // Resolve penetration
      Vector2D normal = delta.normalized;
      double penetration = minDist - dist;
      puckPos = puckPos + (normal * penetration);

      // Reflect velocity
      Vector2D relativeVel = puckVel - paddleVel;
      double speed = relativeVel.dot(normal);
      
      if (speed < 0) {
        // Bounce formula with some restitution and energy addition from paddle
        double restitution = 0.8;
        puckVel = puckVel - (normal * (speed * (1 + restitution)));
        
        // Add a bit of paddle velocity to the puck to "hit" it
        puckVel = puckVel + (paddleVel * 0.5);
      }
    }
  }

  void updatePaddle(bool isTop, Offset pos, Offset delta) {
    if (isTop) {
      topPaddleVel = Vector2D(delta.dx, delta.dy) * 60; // Approximate velocity
      topPaddle = Vector2D(pos.dx, pos.dy);
      // Constrain Top Paddle
      topPaddle.y = topPaddle.y.clamp(paddleRadius, boardSize.height / 2 - paddleRadius);
      topPaddle.x = topPaddle.x.clamp(paddleRadius, boardSize.width - paddleRadius);
    } else {
      bottomPaddleVel = Vector2D(delta.dx, delta.dy) * 60;
      bottomPaddle = Vector2D(pos.dx, pos.dy);
      // Constrain Bottom Paddle
      bottomPaddle.y = bottomPaddle.y.clamp(boardSize.height / 2 + paddleRadius, boardSize.height - paddleRadius);
      bottomPaddle.x = bottomPaddle.x.clamp(paddleRadius, boardSize.width - paddleRadius);
    }
  }
}
