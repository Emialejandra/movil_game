
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'game.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(const GravityApp());
}

class GravityApp extends StatelessWidget {
  const GravityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gravity Ball',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff8b5cf6),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xff090d20),
        useMaterial3: true,
      ),
      home: const GamePage(),
    );
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final game = GravityGame();

  late final Ticker ticker;

  StreamSubscription<AccelerometerEvent>? subscription;
  Timer? transitionTimer;

  Offset tilt = Offset.zero;
  double tiltZ = 0;

  Duration? last;

  bool manual = false;
  bool sensorError = false;
  bool foreground = true;
  bool paused = false;
  bool transitioning = false;

  Color get levelColor {
    switch (game.level) {
      case 1:
        return const Color(0xff38bdf8);
      case 2:
        return const Color(0xffc084fc);
      case 3:
        return const Color(0xffff7849);
      default:
        return Colors.cyanAccent;
    }
  }

  String get levelName => game.levelName;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    ticker = createTicker(tick)..start();

    listen();
  }

  void listen() {
    subscription = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(
      (event) {
        if (!manual) {
          tilt = Offset(-event.x, event.y);
          tiltZ = event.z;
        }
      },
      onError: (Object error) {
        if (mounted) {
          setState(() {
            sensorError = true;
            manual = true;
            tilt = Offset.zero;
            tiltZ = 0;
          });
        }
      },
    );
  }

  void showMessage(String message, Color color) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  void beginLevelTransition() {
    transitionTimer?.cancel();

    setState(() {
      transitioning = true;
      game.running = false;
      tilt = Offset.zero;
      last = null;
    });

    transitionTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;

      setState(() {
        transitioning = false;
        game.transitioning = false;
        game.running = true;
        paused = false;
        tilt = Offset.zero;
        last = null;
      });
    });
  }

  void tick(Duration now) {
    final dt = last == null
        ? 0.0
        : ((now - last!).inMicroseconds / 1000000)
            .clamp(0.0, .035)
            .toDouble();

    last = now;

    if (!foreground || !game.running || transitioning) return;

    final event = game.step(tilt, dt);

    switch (event) {
      case GravityGame.targetCollected:
        HapticFeedback.selectionClick();
        break;

      case GravityGame.coinCollected:
        HapticFeedback.lightImpact();
        break;

      case GravityGame.shieldCollected:
        HapticFeedback.mediumImpact();
        showMessage(
          '¡Escudo activado! Ahora tienes protección.',
          Colors.cyan,
        );
        break;

      case GravityGame.collision:
        HapticFeedback.heavyImpact();

        if (game.hasShield) {
          showMessage(
            '¡Choque bloqueado por el escudo!',
            Colors.cyan,
          );
        } else if (game.lives > 0) {
          showMessage(
            '¡Cuidado! Has perdido una vida.',
            Colors.redAccent,
          );
        } else {
          showMessage(
            '¡Juego terminado!',
            Colors.redAccent,
          );
        }
        break;

      case GravityGame.levelCompleted:
        HapticFeedback.heavyImpact();
        beginLevelTransition();
        break;

      case GravityGame.gameCompleted:
        HapticFeedback.heavyImpact();
        showMessage(
          '¡Felicidades! Has completado todos los niveles.',
          Colors.green,
        );
        break;
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb && state == AppLifecycleState.inactive) {
      return;
    }

    foreground = state == AppLifecycleState.resumed;

    if (!foreground) {
      subscription?.pause();
      tilt = Offset.zero;
      tiltZ = 0;
    } else {
      if (subscription?.isPaused ?? false) {
        subscription?.resume();
      }

      last = null;
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    transitionTimer?.cancel();
    subscription?.cancel();
    ticker.dispose();

    super.dispose();
  }

  void start() {
    transitionTimer?.cancel();

    setState(() {
      if (game.lives == 0 || game.victory) {
        game.reset(game.size);
      }

      transitioning = false;
      game.transitioning = false;
      game.running = true;
      paused = false;
      tilt = Offset.zero;
      last = null;
    });
  }

  void pause() {
    setState(() {
      game.running = false;
      paused = true;
      tilt = Offset.zero;
    });
  }

  void restart() {
    transitionTimer?.cancel();

    setState(() {
      game.reset(game.size);
      transitioning = false;
      paused = false;
      tilt = Offset.zero;
      last = null;
    });
  }

  Widget direction(IconData icon, Offset value) {
    return Listener(
      onPointerDown: (_) => tilt = value,
      onPointerUp: (_) => tilt = Offset.zero,
      onPointerCancel: (_) => tilt = Offset.zero,
      child: Container(
        margin: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: const Color(0xff222b4c),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 30, color: Colors.white),
        ),
      ),
    );
  }

  Widget informationCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 12,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: const Color(0xff171f3b),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget levelBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: levelColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: levelColor.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.public, color: levelColor, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'ZONA: $levelName',
              style: TextStyle(
                color: levelColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
          ),
          Text(
            'NIVEL ${game.level}',
            style: TextStyle(
              color: levelColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget gameOverlay() {
    String title;
    String description;
    String buttonText;
    IconData icon;
    Color color;

    if (game.victory) {
      title = '¡VICTORIA!';
      description = 'Has completado los tres niveles de Gravity Ball.\n'
          'Puntuación final: ${game.score}';
      buttonText = 'Jugar nuevamente';
      icon = Icons.emoji_events;
      color = Colors.amber;
    } else if (game.lives == 0) {
      title = 'JUEGO TERMINADO';
      description = 'Te has quedado sin vidas.\n'
          'Puntuación: ${game.score}';
      buttonText = 'Intentar nuevamente';
      icon = Icons.favorite_border;
      color = Colors.redAccent;
    } else if (paused) {
      title = 'JUEGO EN PAUSA';
      description = 'Tu aventura está detenida.';
      buttonText = 'Continuar';
      icon = Icons.pause_circle;
      color = Colors.cyanAccent;
    } else {
      title = 'GRAVITY BALL';
      description = 'Inclina tu teléfono para mover la pelota.\n\n'
          'Recoge los objetivos verdes y las monedas. '
          'Consigue escudos y evita los obstáculos.';
      buttonText = 'Jugar / continuar';
      icon = Icons.sports_esports;
      color = levelColor;
    }

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          width: 360,
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xff141b36),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: color.withValues(alpha: 0.6),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.18),
                blurRadius: 25,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 38),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: color,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white70,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: start,
                  icon: Icon(
                    game.victory || game.lives == 0
                        ? Icons.refresh
                        : Icons.play_arrow,
                  ),
                  label: Text(buttonText),
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget transitionOverlay() {
    return Center(
      child: Container(
        width: 300,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xff10152b).withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: levelColor,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: levelColor.withValues(alpha: 0.35),
              blurRadius: 30,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome,
              size: 48,
              color: levelColor,
            ),
            const SizedBox(height: 12),
            const Text(
              '¡NIVEL COMPLETADO!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 19,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'PREPARANDO NIVEL ${game.level}',
              style: TextStyle(
                color: levelColor,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              levelName,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            CircularProgressIndicator(
              color: levelColor,
              strokeWidth: 4,
            ),
            const SizedBox(height: 12),
            const Text(
              'Prepárate para continuar...',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff101731),
        title: const Text('Gravity Ball · Flutter'),
        actions: [
          if (game.running)
            IconButton(
              tooltip: 'Pausar',
              onPressed: pause,
              icon: const Icon(Icons.pause_circle_outline),
            ),
          IconButton(
            tooltip: 'Reiniciar',
            onPressed: restart,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 5),
              child: Row(
                children: [
                  informationCard(
                    icon: Icons.stars,
                    label: 'PUNTOS',
                    value: '${game.score}',
                    color: Colors.amber,
                  ),
                  const SizedBox(width: 8),
                  informationCard(
                    icon: Icons.favorite,
                    label: 'VIDAS',
                    value: '${game.lives}',
                    color: Colors.redAccent,
                  ),
                  const SizedBox(width: 8),
                  informationCard(
                    icon: Icons.layers,
                    label: 'NIVEL',
                    value: '${game.level}/3',
                    color: levelColor,
                  ),
                ],
              ),
            ),

            // Identificación visual del escenario.
            levelBanner(),

            // Progreso de objetivos.
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 9,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Progreso del nivel',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '${game.targetsCollected}/${GravityGame.targetsPerLevel}',
                        style: TextStyle(
                          color: levelColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: game.targetsCollected /
                          GravityGame.targetsPerLevel,
                      minHeight: 9,
                      backgroundColor: Colors.white12,
                      color: levelColor,
                    ),
                  ),
                ],
              ),
            ),

            // Monedas y escudo.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.monetization_on,
                    color: Colors.amber,
                    size: 20,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Monedas restantes: ${game.coins.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.shield,
                    color: game.hasShield
                        ? Colors.cyanAccent
                        : Colors.white30,
                    size: 20,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    game.hasShield ? 'Escudo activo' : 'Sin escudo',
                    style: TextStyle(
                      color: game.hasShield
                          ? Colors.cyanAccent
                          : Colors.white54,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Área de juego.
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final newSize = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );

                    if (newSize != game.size) {
                      game.reset(newSize);
                      paused = false;
                      transitioning = false;
                      transitionTimer?.cancel();
                    }

                    return ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomPaint(
                            painter: GamePainter(game),
                          ),
                          if (transitioning)
                            transitionOverlay()
                          else if (!game.running)
                            gameOverlay(),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // Control manual.
            if (manual) ...[
              const Text(
                'CONTROL MANUAL',
                style: TextStyle(
                  color: Colors.white54,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  letterSpacing: 1,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  direction(
                    Icons.arrow_back,
                    const Offset(-6, 0),
                  ),
                  direction(
                    Icons.arrow_upward,
                    const Offset(0, -6),
                  ),
                  direction(
                    Icons.arrow_downward,
                    const Offset(0, 6),
                  ),
                  direction(
                    Icons.arrow_forward,
                    const Offset(6, 0),
                  ),
                ],
              ),
            ],

            // Selector de sensor.
            SwitchListTile(
              dense: true,
              activeThumbColor: Colors.cyanAccent,
              title: Text(
                sensorError
                    ? 'Sensor no disponible · Control manual'
                    : 'Control manual',
                style: const TextStyle(fontSize: 13),
              ),
              secondary: Icon(
                manual ? Icons.gamepad : Icons.screen_rotation,
                color: Colors.cyanAccent,
              ),
              value: manual,
              onChanged: (value) {
                setState(() {
                  manual = value;
                  tilt = Offset.zero;
                  tiltZ = 0;
                });
              },
            ),

            // Lecturas del acelerómetro.
            Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xff171f3b),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  sensorValue('X', tilt.dx),
                  sensorValue('Y', tilt.dy),
                  sensorValue('Z', tiltZ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget sensorValue(String axis, double value) {
    return Column(
      children: [
        Text(
          '$axis: ${value.toStringAsFixed(1)} m/s²',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

// ======================================================
// PINTOR DEL JUEGO: FONDOS Y OBSTÁCULOS POR NIVEL
// ======================================================

class GamePainter extends CustomPainter {
  final GravityGame game;

  GamePainter(this.game);

  Color get primaryColor {
    switch (game.level) {
      case 1:
        return const Color(0xff38bdf8);
      case 2:
        return const Color(0xffc084fc);
      case 3:
        return const Color(0xffff7849);
      default:
        return Colors.cyanAccent;
    }
  }

  List<Color> get backgroundColors {
    switch (game.level) {
      case 1:
        return const [
          Color(0xff061b3a),
          Color(0xff092f55),
          Color(0xff071126),
        ];
      case 2:
        return const [
          Color(0xff260b45),
          Color(0xff511b75),
          Color(0xff160b2c),
        ];
      case 3:
        return const [
          Color(0xff3b1010),
          Color(0xff7c2414),
          Color(0xff1d0909),
        ];
      default:
        return const [
          Color(0xff111a3c),
          Color(0xff090d20),
          Color(0xff17113b),
        ];
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Fondo diferente por nivel.
    final background = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: backgroundColors,
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      background,
    );

    // Brillo ambiental.
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.25),
      size.width * 0.55,
      Paint()
        ..color = primaryColor.withValues(alpha: 0.07)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          65,
        ),
    );

    // Estrellas.
    final stars = Paint()
      ..color = primaryColor.withValues(alpha: 0.45);

    for (int i = 0; i < 65; i++) {
      final x = (i * 47.7) % size.width;
      final y = (i * 83.3) % size.height;

      canvas.drawCircle(
        Offset(x, y),
        i % 4 == 0 ? 1.8 : 1,
        stars,
      );
    }

    // Obstáculos: materiales y formas según el nivel.
    for (final obstacle in game.obstacles) {
      switch (game.level) {
        case 1:
          drawBlueObstacle(canvas, obstacle);
          break;
        case 2:
          drawPurpleObstacle(canvas, obstacle);
          break;
        case 3:
          drawLavaObstacle(canvas, obstacle);
          break;
      }
    }

    // Monedas.
    for (final coin in game.coins) {
      canvas.drawCircle(
        coin,
        game.coinRadius + 4,
        Paint()..color = Colors.amber.withValues(alpha: 0.18),
      );

      canvas.drawCircle(
        coin,
        game.coinRadius,
        Paint()..color = Colors.amber,
      );

      canvas.drawCircle(
        coin,
        game.coinRadius - 4,
        Paint()..color = const Color(0xffffe9a3),
      );
    }

    // Escudo disponible.
    if (game.shieldPosition != null) {
      final shield = game.shieldPosition!;

      canvas.drawCircle(
        shield,
        16,
        Paint()..color = Colors.cyanAccent.withValues(alpha: 0.2),
      );

      canvas.drawCircle(
        shield,
        11,
        Paint()
          ..color = Colors.cyanAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    // Objetivo verde.
    canvas.drawCircle(
      game.target,
      game.targetRadius + 6,
      Paint()..color = Colors.greenAccent.withValues(alpha: 0.18),
    );

    canvas.drawCircle(
      game.target,
      game.targetRadius,
      Paint()..color = Colors.greenAccent,
    );

    canvas.drawCircle(
      game.target,
      4,
      Paint()..color = Colors.white,
    );

    // Pelota.
    canvas.drawCircle(
      game.ball,
      game.radius + 5,
      Paint()..color = Colors.deepOrange.withValues(alpha: 0.25),
    );

    final ballPaint = Paint()
      ..shader = const RadialGradient(
        colors: [
          Color(0xffffd180),
          Color(0xffff7043),
          Color(0xffd84315),
        ],
      ).createShader(
        Rect.fromCircle(
          center: game.ball,
          radius: game.radius,
        ),
      );

    canvas.drawCircle(
      game.ball,
      game.radius,
      ballPaint,
    );

    canvas.drawCircle(
      game.ball - const Offset(4, 4),
      4,
      Paint()..color = Colors.white70,
    );

    // Protección visual.
    if (game.hasShield) {
      canvas.drawCircle(
        game.ball,
        game.radius + 9,
        Paint()
          ..color = Colors.cyanAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  // NIVEL 1: barreras metálicas de energía azul.
  void drawBlueObstacle(Canvas canvas, Rect obstacle) {
    final rect = RRect.fromRectAndRadius(
      obstacle,
      const Radius.circular(8),
    );

    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xff38bdf8).withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          9,
        ),
    );

    canvas.drawRRect(
      rect,
      Paint()..color = const Color(0xff075985),
    );

    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xff67e8f9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    canvas.drawLine(
      Offset(obstacle.left + 8, obstacle.center.dy),
      Offset(obstacle.right - 8, obstacle.center.dy),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2,
    );
  }

  // NIVEL 2: cristales violetas.
  void drawPurpleObstacle(Canvas canvas, Rect obstacle) {
    final center = obstacle.center;

    final path = Path()
      ..moveTo(center.dx, obstacle.top - 5)
      ..lineTo(obstacle.right, obstacle.top)
      ..lineTo(obstacle.right - 5, center.dy)
      ..lineTo(center.dx, obstacle.bottom + 5)
      ..lineTo(obstacle.left + 5, center.dy)
      ..lineTo(obstacle.left, obstacle.top)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xffc026d3).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          10,
        ),
    );

    canvas.drawPath(
      path,
      Paint()..color = const Color(0xff7e22ce),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xffe879f9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    canvas.drawLine(
      Offset(center.dx - 10, center.dy),
      Offset(center.dx + 10, center.dy),
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 2,
    );
  }

  // NIVEL 3: barreras de lava y energía volcánica.
  void drawLavaObstacle(Canvas canvas, Rect obstacle) {
    final path = Path()
      ..moveTo(obstacle.left, obstacle.top + 3)
      ..lineTo(obstacle.left + 12, obstacle.top - 4)
      ..lineTo(obstacle.left + 25, obstacle.top + 3)
      ..lineTo(obstacle.center.dx, obstacle.top - 5)
      ..lineTo(obstacle.right - 20, obstacle.top + 3)
      ..lineTo(obstacle.right, obstacle.top - 2)
      ..lineTo(obstacle.right, obstacle.bottom - 3)
      ..lineTo(obstacle.left, obstacle.bottom);

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xffff4500).withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          10,
        ),
    );

    canvas.drawPath(
      path,
      Paint()..color = const Color(0xffb91c1c),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xffffb347)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    canvas.drawLine(
      Offset(obstacle.left + 8, obstacle.center.dy),
      Offset(obstacle.right - 8, obstacle.center.dy),
      Paint()
        ..color = const Color(0xffffe0a3)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) {
    return true;
  }
}
