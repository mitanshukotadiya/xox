import 'dart:math';
import 'package:flutter/material.dart';
import '../../../utils/constants.dart';

class TubeState {
  List<Color> colors; // Bottom to Top
  final int capacity;

  TubeState(this.colors, {this.capacity = 4});

  bool get isFull => colors.length == capacity;
  bool get isEmpty => colors.isEmpty;
  bool get isCompleted => isFull && colors.every((c) => c == colors.first);
  
  Color? get topColor => colors.isNotEmpty ? colors.last : null;

  // The number of contiguous blocks of the top color
  int get topColorCount {
    if (isEmpty) return 0;
    int count = 1;
    for (int i = colors.length - 2; i >= 0; i--) {
      if (colors[i] == colors.last) count++;
      else break;
    }
    return count;
  }
}

class WaterSortLogic {
  List<TubeState> tubes = [];
  int currentLevel = 1;
  int moves = 0;
  List<List<List<Color>>> history = []; // To undo

  static const List<Color> _gameColors = [
    AppColors.neonCyan,
    AppColors.neonPink,
    AppColors.neonGreen,
    AppColors.neonYellow,
    AppColors.neonBlue,
    AppColors.neonOrange,
    AppColors.neonPurple,
    AppColors.neonRed,
  ];

  void generateLevel(int level) {
    currentLevel = level;
    moves = 0;
    history.clear();
    tubes.clear();

    Random rnd = Random();
    
    // As level goes up, increase tubes. Min 6 total (4 colored + 2 empty)
    int numColored = 4 + (level ~/ 5);
    if (numColored > 8) numColored = 8; // Max 8 colored tubes + 2 empty = 10 tubes max
    int totalTubes = numColored + 2;
    
    List<Color> levelColors = _gameColors.take(numColored).toList();
    List<Color> pool = [];
    
    // 4 units of each color
    for (Color c in levelColors) {
      pool.addAll(List.filled(4, c));
    }
    
    // Shuffle pool heavily
    pool.shuffle(rnd);
    
    // Ensure no tube is complete initially
    bool goodGenerate = false;
    while (!goodGenerate) {
      pool.shuffle(rnd);
      goodGenerate = true;
      for (int i = 0; i < numColored; i++) {
        var tubeColors = pool.sublist(i * 4, i * 4 + 4);
        if (tubeColors.every((c) => c == tubeColors.first)) {
          goodGenerate = false;
          break;
        }
      }
    }

    for (int i = 0; i < numColored; i++) {
      tubes.add(TubeState(pool.sublist(i * 4, i * 4 + 4)));
    }
    // Empty tubes
    tubes.add(TubeState([]));
    tubes.add(TubeState([]));
    
    _saveState(); // Save initial state
  }

  void restartLevel() {
    if (history.isNotEmpty) {
      _loadState(history.first);
      history.clear();
      _saveState();
      moves = 0;
    }
  }

  bool canPour(int fromId, int toId) {
    if (fromId == toId) return false;
    TubeState fromTube = tubes[fromId];
    TubeState toTube = tubes[toId];

    if (fromTube.isEmpty) return false;
    if (toTube.isFull) return false;
    
    // Can pour if destination is empty OR top colors match
    if (toTube.isEmpty) return true;
    return fromTube.topColor == toTube.topColor;
  }

  bool pour(int fromId, int toId) {
    if (!canPour(fromId, toId)) return false;

    _saveState();

    TubeState fromTube = tubes[fromId];
    TubeState toTube = tubes[toId];

    // Figure out how much we can pour
    int availableSpace = toTube.capacity - toTube.colors.length;
    int amountToPour = min(fromTube.topColorCount, availableSpace);
    
    Color pouringColor = fromTube.topColor!;
    
    for (int i = 0; i < amountToPour; i++) {
      fromTube.colors.removeLast();
      toTube.colors.add(pouringColor);
    }
    moves++;
    return true;
  }

  void _saveState() {
    List<List<Color>> state = [];
    for (var tube in tubes) {
      state.add(List.from(tube.colors));
    }
    this.history.add(state);
  }

  void _loadState(List<List<Color>> state) {
    tubes = state.map((colors) => TubeState(List.from(colors))).toList();
  }

  void undo() {
    if (history.length > 1) { // 1st item is initial state
      history.removeLast(); // discard current
      _loadState(history.last);
      moves--;
    }
  }

  bool checkWin() {
    for (var tube in tubes) {
      // Must be either completely empty OR fully complete
      if (!tube.isEmpty && !tube.isCompleted) return false;
    }
    return true;
  }
}
