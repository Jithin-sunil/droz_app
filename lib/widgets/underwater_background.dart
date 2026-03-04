import 'dart:math';
import 'package:flutter/material.dart';
import 'package:wave/wave.dart';
import 'package:wave/config.dart';

class UnderwaterBackground extends StatefulWidget {
  final Widget child;

  const UnderwaterBackground({Key? key, required this.child}) : super(key: key);

  @override
  State<UnderwaterBackground> createState() => _UnderwaterBackgroundState();
}

class _UnderwaterBackgroundState extends State<UnderwaterBackground>
    with TickerProviderStateMixin {
  late AnimationController _fishController;
  late AnimationController _bubbleController;
  final Random _random = Random();

  List<FishParams> _fishes = [];
  List<BubbleParams> _bubbles = [];

  @override
  void initState() {
    super.initState();
    // Controllers
    _fishController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
    _bubbleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    // Generate initial parameters
    for (int i = 0; i < 5; i++) {
      _fishes.add(_generateFish());
    }
    for (int i = 0; i < 20; i++) {
      _bubbles.add(_generateBubble());
    }

    _fishController.addListener(() {
      for (var fish in _fishes) {
        fish.x += fish.speedX;
        fish.y += sin(fish.x * 0.05) * 0.5; // subtle wave motion
        if (fish.x > MediaQuery.of(context).size.width + 100 || fish.x < -100) {
          fish.reset(
            MediaQuery.of(context).size.width,
            MediaQuery.of(context).size.height,
          );
        }
      }
      setState(() {});
    });

    _bubbleController.addListener(() {
      for (var bubble in _bubbles) {
        bubble.y -= bubble.speed;
        bubble.x += sin(bubble.y * 0.05) * 0.5;
        if (bubble.y < -50) {
          bubble.reset(
            MediaQuery.of(context).size.width,
            MediaQuery.of(context).size.height,
          );
        }
      }
      setState(() {});
    });
  }

  FishParams _generateFish() {
    bool isLeftToRight = _random.nextBool();
    return FishParams(
      x: isLeftToRight
          ? -50 - _random.nextDouble() * 200
          : 1000 + _random.nextDouble() * 200,
      y: 100 + _random.nextDouble() * 400,
      speedX: isLeftToRight
          ? 0.5 + _random.nextDouble() * 1.5
          : -0.5 - _random.nextDouble() * 1.5,
      size: 30 + _random.nextDouble() * 40,
      isLeftToRight: isLeftToRight,
      color: Colors.white.withValues(alpha: 0.15 + _random.nextDouble() * 0.2),
    );
  }

  BubbleParams _generateBubble() {
    return BubbleParams(
      x: _random.nextDouble() * 1000,
      y: 800 + _random.nextDouble() * 500,
      speed: 1.0 + _random.nextDouble() * 2.0,
      size: 5 + _random.nextDouble() * 15,
    );
  }

  @override
  void dispose() {
    _fishController.dispose();
    _bubbleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // If layout hasn't built yet
    final screenWidth = MediaQuery.of(context).size.width;

    // Safety check for initializing random positions relative to actual width/height
    for (var bubble in _bubbles) {
      if (bubble.x > screenWidth && screenWidth > 0) {
        bubble.x = _random.nextDouble() * screenWidth;
      }
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF003D66), // Deep sea top
            Color(0xFF001A33), // Abyss bottom
          ],
        ),
      ),
      child: Stack(
        children: [
          // Bubbles
          ..._bubbles.map((bubble) {
            return Positioned(
              left: bubble.x,
              top: bubble.y,
              child: Container(
                width: bubble.size,
                height: bubble.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
            );
          }),

          // Fishes
          ..._fishes.map((fish) {
            return Positioned(
              left: fish.x,
              top: fish.y,
              child: Transform(
                alignment: Alignment.center,
                transform:
                    fish.isLeftToRight ? Matrix4.identity() : Matrix4.identity()
                      ..scale(-1.0, 1.0, 1.0),
                child: Icon(Icons.set_meal, color: fish.color, size: fish.size),
              ),
            );
          }),

          // Animated Waves at the bottom
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 150,
              width: double.infinity,
              child: WaveWidget(
                config: CustomConfig(
                  colors: [
                    const Color(0xFF00E5FF).withValues(alpha: 0.1),
                    const Color(0xFF00E5FF).withValues(alpha: 0.2),
                    const Color(0xFF00E5FF).withValues(alpha: 0.3),
                  ],
                  durations: [35000, 19440, 10800],
                  heightPercentages: [0.20, 0.23, 0.25],
                  blur: const MaskFilter.blur(BlurStyle.solid, 10),
                ),
                waveAmplitude: 20,
                backgroundColor: Colors.transparent,
                size: const Size(double.infinity, double.infinity),
              ),
            ),
          ),

          // Main content
          Positioned.fill(child: widget.child),
        ],
      ),
    );
  }
}

class FishParams {
  double x, y, speedX, size;
  bool isLeftToRight;
  Color color;

  FishParams({
    required this.x,
    required this.y,
    required this.speedX,
    required this.size,
    required this.isLeftToRight,
    required this.color,
  });

  void reset(double width, double height) {
    Random rnd = Random();
    isLeftToRight = rnd.nextBool();
    x = isLeftToRight ? -100.0 : width + 100.0;
    y = 50 + rnd.nextDouble() * (height - 200);
    speedX = isLeftToRight
        ? 0.5 + rnd.nextDouble() * 1.5
        : -0.5 - rnd.nextDouble() * 1.5;
    size = 30 + rnd.nextDouble() * 40;
    color = Colors.white.withValues(alpha: 0.15 + rnd.nextDouble() * 0.2);
  }
}

class BubbleParams {
  double x, y, speed, size;

  BubbleParams({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
  });

  void reset(double width, double height) {
    Random rnd = Random();
    x = rnd.nextDouble() * width;
    y = height + 50.0;
    speed = 1.0 + rnd.nextDouble() * 2.0;
    size = 5 + rnd.nextDouble() * 15;
  }
}
