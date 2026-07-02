import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../config/theme.dart';

class AiMascot extends StatefulWidget {
  final double size;
  final VoidCallback? onTap;
  final bool isSpeaking;
  final bool isListening;
  final bool showHoverGreeting;

  const AiMascot({
    super.key,
    this.size = 64,
    this.onTap,
    this.isSpeaking = false,
    this.isListening = false,
    this.showHoverGreeting = false,
  });

  @override
  State<AiMascot> createState() => _AiMascotState();
}

class _AiMascotState extends State<AiMascot>
    with TickerProviderStateMixin {
  late AnimationController _floatCtrl;
  late AnimationController _pulseCtrl;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void didUpdateWidget(AiMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSpeaking && !oldWidget.isSpeaking) {
      _pulseCtrl.repeat(reverse: true);
    } else if (!widget.isSpeaking && oldWidget.isSpeaking) {
      _pulseCtrl.stop();
      _pulseCtrl.reset();
    }
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_floatCtrl, _pulseCtrl]),
      builder: (context, _) {
        final floatY = -4 + (_floatCtrl.value * 8);
        final scale = widget.isSpeaking
            ? 1.0 + (_pulseCtrl.value * 0.04)
            : 1.0;
        final glowOpacity = widget.isSpeaking
            ? 0.3 + (_pulseCtrl.value * 0.2)
            : 0.15;

        return MouseRegion(
          onEnter: (_) {
            if (widget.showHoverGreeting) {
              setState(() => _isHovered = true);
            }
          },
          onExit: (_) {
            if (widget.showHoverGreeting) {
              setState(() => _isHovered = false);
            }
          },
          child: GestureDetector(
            onTap: widget.onTap,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, floatY),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: widget.size + 20,
                        height: widget.size + 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.electricBlue
                                  .withOpacity(glowOpacity),
                              blurRadius: 20 + (_pulseCtrl.value * 10),
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      Transform.scale(
                        scale: scale,
                        child: SizedBox(
                          width: widget.size,
                          height: widget.size,
                          child: ClipRRect(
                            borderRadius:
                                BorderRadius.circular(widget.size / 4),
                            child: Lottie.network(
                              'https://assets2.lottiefiles.com/packages/lf20_p1qiwsfa.json',
                              width: widget.size,
                              height: widget.size,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  _buildFallback(),
                            ),
                          ),
                        ),
                      ),
                      if (widget.isListening)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.red.withOpacity(0.6),
                                  blurRadius: 6,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_isHovered && widget.showHoverGreeting)
                  Positioned(
                    top: -8,
                    child: _buildGreetingBubble(),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGreetingBubble() {
    return AnimatedScale(
      scale: 1.0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.electricBlue,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppTheme.electricBlue.withOpacity(0.4),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Hiii 👋',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallback() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF4A90D9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(widget.size / 4),
        boxShadow: [
          BoxShadow(
            color: AppTheme.electricBlue.withOpacity(0.3),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.smart_toy_rounded,
            color: Colors.white.withOpacity(0.9),
            size: widget.size * 0.5,
          ),
          Positioned(
            top: widget.size * 0.15,
            child: Container(
              width: widget.size * 0.12,
              height: widget.size * 0.06,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.6),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
