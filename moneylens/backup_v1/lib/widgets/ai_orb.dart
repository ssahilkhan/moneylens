import 'dart:math';
import 'package:flutter/material.dart';
import '../config/theme.dart';

enum AiOrbState { idle, greeting, listening, thinking, success }

class AiOrb extends StatefulWidget {
  final double size;
  final VoidCallback? onTap;
  final AiOrbState state;
  final bool hovered;
  final String userName;

  const AiOrb({
    super.key,
    this.size = 64,
    this.onTap,
    this.state = AiOrbState.idle,
    this.hovered = false,
    this.userName = 'there',
  });

  @override
  State<AiOrb> createState() => _AiOrbState();
}

class _AiOrbState extends State<AiOrb> with TickerProviderStateMixin {
  late AnimationController _floatCtrl;
  late AnimationController _breathCtrl;
  late AnimationController _glowCtrl;
  late AnimationController _particleCtrl;
  late AnimationController _waveCtrl;
  late AnimationController _greetingCtrl;
  late AnimationController _successCtrl;

  final List<_Particle> _particles = [];
  final Random _rand = Random();

  @override
  void initState() {
    super.initState();

    _floatCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))
      ..repeat(reverse: true);

    _breathCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..repeat(reverse: true);

    _glowCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);

    _particleCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat();

    _waveCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2));

    _greetingCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));

    _successCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

    _initParticles();
  }

  void _initParticles() {
    _particles.clear();
    for (var i = 0; i < 12; i++) {
      _particles.add(_Particle(
        angle: _rand.nextDouble() * pi * 2,
        distance: 0.3 + _rand.nextDouble() * 0.4,
        speed: 0.5 + _rand.nextDouble() * 0.5,
        size: 1.5 + _rand.nextDouble() * 2.5,
        opacity: 0.3 + _rand.nextDouble() * 0.5,
        phase: _rand.nextDouble() * pi * 2,
      ));
    }
  }

  @override
  void didUpdateWidget(AiOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state != oldWidget.state) {
      _onStateChanged(widget.state);
    }
  }

  void _onStateChanged(AiOrbState state) {
    switch (state) {
      case AiOrbState.greeting:
        _greetingCtrl.forward(from: 0);
        break;
      case AiOrbState.listening:
        _waveCtrl.repeat(period: const Duration(seconds: 2));
        break;
      case AiOrbState.thinking:
        _waveCtrl.repeat(period: const Duration(seconds: 1));
        break;
      case AiOrbState.success:
        _successCtrl.forward(from: 0).then((_) => _successCtrl.reverse());
        _waveCtrl.stop();
        break;
      case AiOrbState.idle:
        _waveCtrl.stop();
        _waveCtrl.reset();
        break;
    }
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _breathCtrl.dispose();
    _glowCtrl.dispose();
    _particleCtrl.dispose();
    _waveCtrl.dispose();
    _greetingCtrl.dispose();
    _successCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _floatCtrl, _breathCtrl, _glowCtrl, _particleCtrl,
        _waveCtrl, _greetingCtrl, _successCtrl,
      ]),
      builder: (context, _) {
        final floatY = sin(_floatCtrl.value * pi * 2) * 5;
        final breathScale = 1.0 + (_breathCtrl.value * 0.02);
        final baseGlow = _glowCtrl.value;
        final waveProgress = _waveCtrl.value;
        final greetValue = _greetingCtrl.value;
        final successValue = _successCtrl.value;

        final glowIntensity = 0.15 +
            baseGlow * 0.15 +
            (widget.state == AiOrbState.listening ? waveProgress * 0.2 : 0) +
            (widget.state == AiOrbState.thinking ? 0.2 : 0) +
            (successValue * 0.4);

        final pulseDuration = widget.state == AiOrbState.listening
            ? 0.3
            : widget.state == AiOrbState.thinking
                ? 0.2
                : 0.5;

        final successBounce = successValue > 0
            ? 1.0 + sin(successValue * pi * 3) * 0.06 * (1 - successValue)
            : 1.0;

        final scale = breathScale *
            successBounce *
            (widget.hovered ? 1.08 : 1.0) *
            (greetValue > 0 ? 1.0 + (1 - greetValue) * 0.05 : 1.0);

        return GestureDetector(
          onTap: widget.onTap,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Floating container
              Transform.translate(
                offset: Offset(0, floatY),
                child: Transform.scale(
                  scale: scale,
                  child: SizedBox(
                    width: widget.size + 40,
                    height: widget.size + 40,
                    child: CustomPaint(
                      painter: _OrbPainter(
                        glowIntensity: glowIntensity,
                        waveProgress: waveProgress,
                        particleProgress: _particleCtrl.value,
                        particles: _particles,
                        showParticles: widget.state == AiOrbState.thinking,
                        showWaves: widget.state == AiOrbState.listening ||
                            widget.state == AiOrbState.thinking,
                        pulseDuration: pulseDuration,
                        greetingValue: greetValue,
                        successValue: successValue,
                        hovered: widget.hovered,
                      ),
                      size: Size(widget.size + 40, widget.size + 40),
                    ),
                  ),
                ),
              ),
              // Greeting bubble
              if (greetValue > 0 && greetValue < 1)
                Positioned(
                  top: -8 - (1 - greetValue) * 20,
                  child: Opacity(
                    opacity: greetValue,
                    child: Transform.scale(
                      scale: 0.5 + greetValue * 0.5,
                      child: _buildGreetingBubble(),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGreetingBubble() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.electricBlue, AppTheme.purple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.electricBlue.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '👋',
            style: TextStyle(fontSize: widget.size * 0.18),
          ),
          const SizedBox(width: 6),
          Text(
            'Hi ${widget.userName}!',
            style: TextStyle(
              color: Colors.white,
              fontSize: widget.size * 0.16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  final double glowIntensity;
  final double waveProgress;
  final double particleProgress;
  final List<_Particle> particles;
  final bool showParticles;
  final bool showWaves;
  final double pulseDuration;
  final double greetingValue;
  final double successValue;
  final bool hovered;

  _OrbPainter({
    required this.glowIntensity,
    required this.waveProgress,
    required this.particleProgress,
    required this.particles,
    required this.showParticles,
    required this.showWaves,
    required this.pulseDuration,
    required this.greetingValue,
    required this.successValue,
    required this.hovered,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 20;

    _drawOuterGlow(canvas, center, radius);
    if (showWaves) _drawWaveRings(canvas, center, radius);
    _drawOrbBody(canvas, center, radius);
    _drawInnerHighlight(canvas, center, radius);
    if (showParticles) _drawParticles(canvas, center, radius);
    if (successValue > 0) _drawSuccessFlash(canvas, center, radius);
  }

  void _drawOuterGlow(Canvas canvas, Offset center, double radius) {
    final glowRadius = radius * (1.8 + glowIntensity * 0.5);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.electricBlue.withOpacity(glowIntensity * 0.6),
          AppTheme.purple.withOpacity(glowIntensity * 0.3),
          Colors.transparent,
        ],
        stops: [0.2, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);
  }

  void _drawWaveRings(Canvas canvas, Offset center, double radius) {
    final ringCount = 3;
    for (var i = 0; i < ringCount; i++) {
      final progress = (waveProgress + i / ringCount) % 1.0;
      final ringRadius = radius * (1.0 + progress * 0.8);
      final opacity = (1.0 - progress) * 0.3;
      final ringPaint = Paint()
        ..color = AppTheme.electricBlue.withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * (1.0 - progress);
      canvas.drawCircle(center, ringRadius, ringPaint);
    }
  }

  void _drawOrbBody(Canvas canvas, Offset center, double radius) {
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        colors: const [
          Color(0xFF7C3AED),
          Color(0xFF4A90D9),
          Color(0xFF1E3A5F),
        ],
        stops: [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, bodyPaint);

    final edgePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.electricBlue.withOpacity(0.4),
          Colors.transparent,
        ],
        stops: [0.7, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, edgePaint);
  }

  void _drawInnerHighlight(Canvas canvas, Offset center, double radius) {
    final highlightCenter = Offset(
      center.dx - radius * 0.2,
      center.dy - radius * 0.25,
    );
    final highlightRadius = radius * 0.45;
    final highlightPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withOpacity(0.25),
          Colors.white.withOpacity(0.05),
          Colors.transparent,
        ],
        stops: [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: highlightCenter, radius: highlightRadius));
    canvas.drawCircle(highlightCenter, highlightRadius, highlightPaint);
  }

  void _drawParticles(Canvas canvas, Offset center, double radius) {
    for (final p in particles) {
      final angle = p.angle + particleProgress * p.speed * pi * 2;
      final distance = radius * p.distance;
      final x = center.dx + cos(angle) * distance;
      final y = center.dy + sin(angle) * distance;
      final particlePaint = Paint()
        ..color = Colors.white.withOpacity(p.opacity * (0.5 + sin(particleProgress * pi * 2 + p.phase) * 0.5));
      canvas.drawCircle(Offset(x, y), p.size, particlePaint);

      final linePaint = Paint()
        ..color = Colors.white.withOpacity(p.opacity * 0.15)
        ..strokeWidth = 0.5;
      canvas.drawLine(center, Offset(x, y), linePaint);
    }
  }

  void _drawSuccessFlash(Canvas canvas, Offset center, double radius) {
    final flashOpacity = successValue < 0.5
        ? successValue * 2 * 0.6
        : (1 - successValue) * 2 * 0.6;
    final flashPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withOpacity(flashOpacity),
          Colors.transparent,
        ],
        stops: [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.5));
    canvas.drawCircle(center, radius * 1.5, flashPaint);
  }

  @override
  bool shouldRepaint(_OrbPainter old) => true;
}

class _Particle {
  final double angle;
  final double distance;
  final double speed;
  final double size;
  final double opacity;
  final double phase;

  const _Particle({
    required this.angle,
    required this.distance,
    required this.speed,
    required this.size,
    required this.opacity,
    required this.phase,
  });
}
