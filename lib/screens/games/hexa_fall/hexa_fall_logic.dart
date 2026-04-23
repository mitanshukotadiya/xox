import 'dart:math';
import 'package:flutter/material.dart';
import '../../../utils/constants.dart';

class HexNode {
  int q, r; // Axial coordinates
  Color color;
  bool isFalling;

  HexNode(this.q, this.r, this.color, {this.isFalling = false});
}

class HexaFallLogic {
  final int cols = 7;
  final int rows = 12;

  List<HexNode> grid = [];
  HexNode? fallingPiece;
  
  int score = 0;
  int level = 1;
  int fallSpeedMs = 800;
  bool isGameOver = false;

  final List<Color> _colors = [
    AppColors.neonCyan,
    AppColors.neonPink,
    AppColors.neonGreen,
    AppColors.neonYellow,
    AppColors.neonPurple,
  ];

  void init() {
    grid.clear();
    score = 0;
    level = 1;
    fallSpeedMs = 800;
    isGameOver = false;
    _spawnPiece();
  }

  void _spawnPiece() {
    if (isGameOver) return;
    
    int startQ = cols ~/ 2;
    int startR = 0;
    
    // Check if spawn is blocked
    if (_getNodeAt(startQ, startR) != null) {
      isGameOver = true;
      return;
    }
    
    Color randomColor = _colors[Random().nextInt(_colors.length - (5 - min(level, 5)))]; 
    fallingPiece = HexNode(startQ, startR, randomColor, isFalling: true);
  }

  HexNode? _getNodeAt(int q, int r) {
    try {
      return grid.firstWhere((node) => node.q == q && node.r == r);
    } catch (_) {
      return null;
    }
  }

  bool _isValidPosition(int q, int r) {
    if (q < 0 || q >= cols) return false;
    if (r < 0 || r >= rows) return false;
    // For pointy hex in a rectangular shape (odd-q or even-q), we can simplify constraints.
    // Let's use offset coordinates internally for simpler bounds, treating (q,r) as (col, row)
    // where odd rows are shifted half a width right.
    return true;
  }

  void movePiece(int dq) {
    if (fallingPiece == null || isGameOver) return;
    
    int nq = fallingPiece!.q + dq;
    int nr = fallingPiece!.r;
    
    if (_isValidPosition(nq, nr) && _getNodeAt(nq, nr) == null) {
      fallingPiece!.q = nq;
    }
  }

  void dropFast() {
    while (fallingPiece != null && !isGameOver) {
      stepDown();
    }
  }

  void stepDown() {
    if (fallingPiece == null || isGameOver) return;
    
    int nq = fallingPiece!.q;
    int nr = fallingPiece!.r + 1;
    
    if (_isValidPosition(nq, nr) && _getNodeAt(nq, nr) == null) {
      fallingPiece!.r = nr;
    } else {
      // Lock piece
      fallingPiece!.isFalling = false;
      grid.add(fallingPiece!);
      fallingPiece = null;
      _resolveMatches();
      
      if (!isGameOver) {
        _spawnPiece();
      }
    }
  }

  void _resolveMatches() {
    bool foundMatches = true;
    int combo = 1;

    while (foundMatches) {
      foundMatches = false;
      Set<HexNode> toRemove = {};

      for (var node in grid) {
        if (toRemove.contains(node)) continue;

        Set<HexNode> connected = _floodFill(node, node.color);
        if (connected.length >= 3) {
          toRemove.addAll(connected);
          foundMatches = true;
        }
      }

      if (foundMatches) {
        score += (toRemove.length * 10) * combo;
        grid.removeWhere((node) => toRemove.contains(node));
        _applyGravity();
        combo++;
        
        // Next level check
        if (score > level * 500) {
          level++;
          fallSpeedMs = max(200, fallSpeedMs - 50);
        }
      }
    }
  }

  Set<HexNode> _floodFill(HexNode start, Color targetColor) {
    Set<HexNode> visited = {};
    List<HexNode> queue = [start];

    while (queue.isNotEmpty) {
      HexNode current = queue.removeLast();
      if (visited.contains(current)) continue;

      visited.add(current);

      List<HexNode> neighbors = _getNeighbors(current);
      for (var neighbor in neighbors) {
        if (!visited.contains(neighbor) && neighbor.color == targetColor) {
          queue.add(neighbor);
        }
      }
    }
    return visited;
  }

  List<HexNode> _getNeighbors(HexNode node) {
    List<HexNode> neighbors = [];
    // Pointy topped hex neighbors in offset (q=col, r=row) where odd rows are shifted right
    int q = node.q;
    int r = node.r;

    List<List<int>> dirs;
    if (r % 2 == 0) {
      // Even row
      dirs = [[0, -1], [1, 0], [0, 1], [-1, 1], [-1, 0], [-1, -1]];
    } else {
      // Odd row
      dirs = [[1, -1], [1, 0], [1, 1], [0, 1], [-1, 0], [0, -1]];
    }

    for (var dir in dirs) {
      HexNode? neighbor = _getNodeAt(q + dir[0], r + dir[1]);
      if (neighbor != null) {
        neighbors.add(neighbor);
      }
    }
    return neighbors;
  }

  void _applyGravity() {
    bool moved = true;
    while (moved) {
      moved = false;
      // Note: sort bottom to top to pull things down 
      grid.sort((a, b) => b.r.compareTo(a.r));

      for (var node in grid) {
        int nq = node.q;
        int nr = node.r + 1;
        
        if (_isValidPosition(nq, nr) && _getNodeAt(nq, nr) == null) {
          node.r = nr;
          moved = true;
        }
      }
    }
  }
}
