
import 'dart:math';
import 'package:flutter/widgets.dart';

class GravityGame {
  final Random random;

  GravityGame({Random? random}) : random = random ?? Random();

  static const int noEvent = 0;
  static const int targetCollected = 1;
  static const int collision = -1;
  static const int coinCollected = 2;
  static const int shieldCollected = 3;
  static const int levelCompleted = 4;
  static const int gameCompleted = 5;

  static const int targetsPerLevel = 5;
  static const int maximumLevel = 3;

  Size size = Size.zero;

  Offset ball = Offset.zero;
  Offset velocity = Offset.zero;
  Offset target = Offset.zero;

  List<Offset> coins = [];
  List<Rect> obstacles = [];

  Offset? shieldPosition;

  int score = 0;
  int lives = 3;
  int level = 1;
  int targetsCollected = 0;

  bool running = false;
  bool hasShield = false;
  bool victory = false;
  bool transitioning = false;

  double get radius => 14;
  double get targetRadius => 12;
  double get coinRadius => 9;

  String get levelName {
    switch (level) {
      case 1:
        return 'ESPACIO AZUL';
      case 2:
        return 'GALAXIA VIOLETA';
      case 3:
        return 'ZONA VOLCÁNICA';
      default:
        return 'GRAVITY BALL';
    }
  }

  void reset(Size s) {
    size = s;
    score = 0;
    lives = 3;
    level = 1;
    targetsCollected = 0;

    running = false;
    victory = false;
    transitioning = false;
    hasShield = false;

    ball = Offset(s.width / 2, s.height / 2);
    velocity = Offset.zero;

    createLevel();
  }

  void createLevel() {
    obstacles = [];

    final obstacleCount = 2 + level;

    for (int i = 0; i < obstacleCount; i++) {
      final y = size.height * (0.22 + i * 0.20);

      final left = i.isEven
          ? size.width * 0.10
          : size.width * 0.55;

      final right = i.isEven
          ? size.width * 0.45
          : size.width * 0.90;

      final top = y.clamp(20.0, size.height - 35.0);

      obstacles.add(
        Rect.fromLTRB(
          left,
          top,
          right,
          min(top + 13 + level * 3, size.height - 10),
        ),
      );
    }

    ball = Offset(size.width / 2, size.height / 2);
    velocity = Offset.zero;

    coins = [];
    shieldPosition = null;
    hasShield = false;

    relocate();
    generateCoins();
    generateShield();
  }

  bool hits(Offset p, double r, Rect rect) {
    final nearest = Offset(
      p.dx.clamp(rect.left, rect.right).toDouble(),
      p.dy.clamp(rect.top, rect.bottom).toDouble(),
    );

    return (p - nearest).distance <= r;
  }

  bool isFreePosition(Offset p, double r) {
    if ((p - ball).distance < radius + r + 12) {
      return false;
    }

    if (obstacles.any((obstacle) => hits(p, r + 4, obstacle))) {
      return false;
    }

    return true;
  }

  Offset randomPosition(double r) {
    for (int i = 0; i < 300; i++) {
      final p = Offset(
        20 + random.nextDouble() * max(0, size.width - 40),
        20 + random.nextDouble() * max(0, size.height - 40),
      );

      if (isFreePosition(p, r)) {
        return p;
      }
    }

    return Offset(size.width * 0.75, size.height * 0.20);
  }

  void relocate() {
    target = randomPosition(targetRadius);
  }

  void generateCoins() {
    coins = List.generate(
      3 + level,
      (_) => randomPosition(coinRadius),
    );
  }

  void generateShield() {
    shieldPosition = randomPosition(12);
  }

  int step(Offset tilt, double dt) {
    if (!running ||
        transitioning ||
        lives <= 0 ||
        victory ||
        size.width < 40 ||
        size.height < 40) {
      return noEvent;
    }

    // Movimiento de la pelota.
    velocity =
        (velocity + tilt * (95 * dt)) *
        pow(0.97, dt * 60).toDouble();

    if (velocity.distance > 450) {
      velocity = velocity / velocity.distance * 450;
    }

    final p = ball + velocity * dt;

    // Rebotes en los bordes.
    if (p.dx < radius || p.dx > size.width - radius) {
      velocity = Offset(-velocity.dx * 0.65, velocity.dy);
    }

    if (p.dy < radius || p.dy > size.height - radius) {
      velocity = Offset(velocity.dx, -velocity.dy * 0.65);
    }

    ball = Offset(
      p.dx.clamp(radius, size.width - radius).toDouble(),
      p.dy.clamp(radius, size.height - radius).toDouble(),
    );

    // Recoger monedas.
    final coinIndex = coins.indexWhere(
      (coin) => (ball - coin).distance <= radius + coinRadius,
    );

    if (coinIndex != -1) {
      coins.removeAt(coinIndex);
      score += 5;
      return coinCollected;
    }

    // Recoger escudo.
    if (shieldPosition != null &&
        (ball - shieldPosition!).distance <= radius + 12) {
      hasShield = true;
      shieldPosition = null;
      return shieldCollected;
    }

    // Colisión con obstáculos.
    if (obstacles.any((obstacle) => hits(ball, radius, obstacle))) {
      if (hasShield) {
        hasShield = false;
      } else {
        lives--;
      }

      ball = Offset(size.width / 2, size.height / 2);
      velocity = Offset.zero;

      if (lives == 0) {
        running = false;
      }

      return collision;
    }

    // Recoger objetivo verde.
    if ((ball - target).distance <= radius + targetRadius) {
      score += 10;
      targetsCollected++;

      // Comprobar si se completaron los cinco objetivos.
      if (targetsCollected >= targetsPerLevel) {
        running = false;

        // Último nivel.
        if (level >= maximumLevel) {
          victory = true;
          return gameCompleted;
        }

        // Preparar el siguiente nivel.
        level++;
        targetsCollected = 0;

        // Recuperar las tres vidas al pasar de nivel.
        lives = 3;

        transitioning = true;

        createLevel();

        running = false;

        return levelCompleted;
      }

      relocate();
      return targetCollected;
    }

    return noEvent;
  }
}
