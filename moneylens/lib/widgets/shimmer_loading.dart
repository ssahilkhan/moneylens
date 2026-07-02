import 'package:flutter/material.dart';
import '../config/theme.dart';

class ShimmerCard extends StatefulWidget {
  final double height;
  final double? width;

  const ShimmerCard({super.key, this.height = 120, this.width});

  @override
  State<ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<ShimmerCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment(-_animation.value, 0),
              end: Alignment(_animation.value, 0),
              colors: [
                AppTheme.cardDark,
                AppTheme.cardLight,
                AppTheme.cardDark,
              ],
            ),
          ),
        );
      },
    );
  }
}
