import 'dart:math';

class CrazyKnifeLogic {
  int level = 1;
  int score = 0;
  
  // Log state
  double logRotation = 0;
  double rotationSpeed = 2.0; // radians per second
  int direction = 1; // 1 or -1
  
  // Knives
  int knivesToThrow = 7;
  List<double> attachedKnives = []; // Angles where knives are stuck
  
  // Throwing state
  bool isKnifeFlying = false;
  double throwY = 0.0; // from 1.0 (bottom) to 0.0 (center)
  
  bool isGameOver = false;
  bool isLevelComplete = false;
  
  double get knifeThreshold => 0.25; // Minimum radian distance between knives

  void initLevel() {
    logRotation = 0;
    attachedKnives.clear();
    isKnifeFlying = false;
    isGameOver = false;
    isLevelComplete = false;
    
    // Level scaling rules
    knivesToThrow = 5 + (level * 2);
    
    // Pre-attach some knives on higher levels?
    if (level > 2) {
      int preAttach = min(level - 1, 4);
      for (int i = 0; i < preAttach; i++) {
        _attachSafeKnife();
      }
    }
    
    _generateSpeed();
  }

  void _attachSafeKnife() {
    double angle;
    bool safe;
    do {
      angle = Random().nextDouble() * 2 * pi;
      safe = true;
      for (var a in attachedKnives) {
        if (_angleDistance(angle, a) < knifeThreshold) {
          safe = false;
          break;
        }
      }
    } while (!safe);
    attachedKnives.add(angle);
  }

  double _angleDistance(double a, double b) {
    double diff = (a - b).abs() % (2 * pi);
    return min(diff, 2 * pi - diff);
  }

  void _generateSpeed() {
    double base = 1.0 + (level * 0.2);
    rotationSpeed = base + (Random().nextDouble() * 1.5);
    direction = Random().nextBool() ? 1 : -1;
  }

  void update(double dt) {
    if (isGameOver || isLevelComplete) return;

    // Rotate log
    logRotation += rotationSpeed * direction * dt;
    logRotation %= (2 * pi);

    // Random speed/dir changes on hard levels
    if (level > 3 && Random().nextDouble() < (0.01 * level * dt)) {
       direction *= -1; // Reverse!
    }

    // Flying knife
    if (isKnifeFlying) {
      throwY -= 3.0 * dt; // fast speed
      
      if (throwY <= 0.15) { // Log radius zone
        _checkCollision();
      }
    }
  }

  void throwKnife() {
    if (isKnifeFlying || knivesToThrow <= 0 || isGameOver || isLevelComplete) return;
    
    isKnifeFlying = true;
    throwY = 0.8; // Starts near bottom
    knivesToThrow--;
  }

  void _checkCollision() {
    isKnifeFlying = false;
    
    // The knife hits from the bottom (pi/2 relative to screen center usually)
    // Relative to log, the impact angle depends on log's current rotation.
    // Screen bottom = pi/2 
    double impactAngle = ((pi/2) - logRotation) % (2 * pi);
    if (impactAngle < 0) impactAngle += 2 * pi;

    bool hit = false;
    for (var a in attachedKnives) {
      if (_angleDistance(impactAngle, a) < knifeThreshold) {
        hit = true;
        break;
      }
    }

    if (hit) {
      isGameOver = true; // Knife hit another knife!
    } else {
      attachedKnives.add(impactAngle);
      score += 10;
      
      if (knivesToThrow == 0) {
        isLevelComplete = true; // Win
        score += level * 50;
      }
    }
  }

  void nextLevel() {
    level++;
    initLevel();
  }

  void restart() {
    level = 1;
    score = 0;
    initLevel();
  }
}
