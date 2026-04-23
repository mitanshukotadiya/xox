import 'dart:math';
import 'package:flutter/material.dart';
import '../utils/constants.dart';

class AnimatedBackground extends StatefulWidget {
  final Widget child;
  
  const AnimatedBackground({super.key, required this.child});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Particle> particles = [];
  final Random random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..addListener(() {
        setState(() {
          for (var p in particles) {
            p.update();
          }
        });
      })
      ..repeat();

    // Initialize particles
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final size = MediaQuery.of(context).size;
      for (int i = 0; i < 50; i++) {
        particles.add(Particle(
          x: random.nextDouble() * size.width,
          y: random.nextDouble() * size.height,
          speed: 0.5 + random.nextDouble() * 1.5,
          size: 1 + random.nextDouble() * 3,
          color: _getRandomNeonColor().withOpacity(0.3 + random.nextDouble() * 0.5),
          screenSize: size,
        ));
      }
    });
  }

  Color _getRandomNeonColor() {
    const colors = [
      AppColors.neonCyan,
      AppColors.neonPurple,
      AppColors.neonPink,
      AppColors.neonGreen,
      AppColors.neonYellow,
    ];
    return colors[random.nextInt(colors.length)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(color: AppColors.background),
        CustomPaint(
          size: Size.infinite,
          painter: ParticlePainter(particles: particles),
        ),
        widget.child,
      ],
    );
  }
}

class Particle {
  double x;
  double y;
  double speed;
  double size;
  Color color;
  Size screenSize;

  Particle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.color,
    required this.screenSize,
  });

  void update() {
    y -= speed;
    if (y < -10) {
      y = screenSize.height + 10;
      x = Random().nextDouble() * screenSize.width;
    }
  }
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;

  ParticlePainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (var p in particles) {
      final paint = Paint()
        ..color = p.color
        ..style = PaintingStyle.fill
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.size / 2);
      canvas.drawCircle(Offset(p.x, p.y), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
