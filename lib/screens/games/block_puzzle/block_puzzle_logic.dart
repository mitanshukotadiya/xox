import 'dart:math';
import 'package:flutter/material.dart';
import '../../../utils/constants.dart';

class PuzzleShape {
  final List<List<int>> matrix;
  final Color color;

  PuzzleShape(this.matrix, this.color);
  
  int get rows => matrix.length;
  int get cols => matrix[0].length;
}

class BlockPuzzleLogic {
  final int boardSize = 10;
  List<List<Color?>> board = [];
  
  List<PuzzleShape?> availableShapes = [];
  
  int score = 0;
  int combo = 0;
  bool isGameOver = false;

  final List<Color> _colors = [
    AppColors.neonCyan, AppColors.neonPink, AppColors.neonGreen, 
    AppColors.neonYellow, AppColors.neonPurple, AppColors.neonRed, AppColors.neonGold
  ];

  final List<List<List<int>>> _shapeTemplates = [
    [[1]], // 1x1
    [[1,1],[1,1]], // 2x2
    [[1,1,1],[1,1,1],[1,1,1]], // 3x3
    [[1,1]], // 1x2
    [[1],[1]], // 2x1
    [[1,1,1]], // 1x3
    [[1],[1],[1]], // 3x1
    [[1,1,1,1]], // 1x4
    [[1],[1],[1],[1]], // 4x1
    [[1,1,1,1,1]], // 1x5
    [[1],[1],[1],[1],[1]], // 5x1
    [[1,1],[1,0]], // Small L
    [[1,1],[0,1]], [[1,0],[1,1]], [[0,1],[1,1]],
    [[1,1,1],[1,0,0],[1,0,0]], // Big L
    [[1,1,1],[0,0,1],[0,0,1]],
    [[1,0,0],[1,0,0],[1,1,1]],
    [[0,0,1],[0,0,1],[1,1,1]],
  ];

  void init() {
    board = List.generate(boardSize, (_) => List.filled(boardSize, null));
    score = 0;
    combo = 0;
    isGameOver = false;
    _generateTriplets();
  }

  void _generateTriplets() {
    availableShapes.clear();
    for (int i = 0; i < 3; i++) {
       availableShapes.add(_getRandomShape());
    }
  }

  PuzzleShape _getRandomShape() {
    var matrix = _shapeTemplates[Random().nextInt(_shapeTemplates.length)];
    var color = _colors[Random().nextInt(_colors.length)];
    return PuzzleShape(matrix, color);
  }

  bool canFit(PuzzleShape shape, int r, int c) {
    if (r + shape.rows > boardSize || c + shape.cols > boardSize) return false;
    
    for (int i = 0; i < shape.rows; i++) {
       for (int j = 0; j < shape.cols; j++) {
          if (shape.matrix[i][j] == 1 && board[r + i][c + j] != null) {
            return false; // Cell taken
          }
       }
    }
    return true;
  }

  bool placeShape(int shapeIndex, int r, int c) {
    if (shapeIndex < 0 || shapeIndex >= availableShapes.length) return false;
    PuzzleShape? shape = availableShapes[shapeIndex];
    if (shape == null) return false;
    
    if (canFit(shape, r, c)) {
      // Place it
      int blocksPlaced = 0;
      for (int i = 0; i < shape.rows; i++) {
        for (int j = 0; j < shape.cols; j++) {
           if (shape.matrix[i][j] == 1) {
             board[r + i][c + j] = shape.color;
             blocksPlaced++;
           }
        }
      }
      
      score += blocksPlaced * 10;
      availableShapes[shapeIndex] = null;
      
      _clearLines();
      
      // If all used, generate new
      if (availableShapes.every((s) => s == null)) {
        _generateTriplets();
      }
      
      _checkGameOver();
      return true;
    }
    return false;
  }

  void _clearLines() {
    List<int> rowsToClear = [];
    List<int> colsToClear = [];
    
    for (int r = 0; r < boardSize; r++) {
      bool full = true;
      for (int c = 0; c < boardSize; c++) {
        if (board[r][c] == null) { full = false; break; }
      }
      if (full) rowsToClear.add(r);
    }
    
    for (int c = 0; c < boardSize; c++) {
      bool full = true;
      for (int r = 0; r < boardSize; r++) {
        if (board[r][c] == null) { full = false; break; }
      }
      if (full) colsToClear.add(c);
    }
    
    int totalLines = rowsToClear.length + colsToClear.length;
    if (totalLines > 0) {
      combo++;
      score += (totalLines * 100) * combo;
      
      for (int r in rowsToClear) {
        for (int c = 0; c < boardSize; c++) board[r][c] = null;
      }
      for (int c in colsToClear) {
        for (int r = 0; r < boardSize; r++) board[r][c] = null;
      }
    } else {
      combo = 0;
    }
  }

  void _checkGameOver() {
    for (var shape in availableShapes) {
       if (shape != null) {
          for (int r = 0; r < boardSize; r++) {
            for (int c = 0; c < boardSize; c++) {
              if (canFit(shape, r, c)) {
                return; // Can fit at least one shape somewhere
              }
            }
          }
       }
    }
    isGameOver = true;
  }
}
