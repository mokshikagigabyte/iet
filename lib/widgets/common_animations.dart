import 'package:flutter/material.dart';

// 1. Fade & Slide Animation
class FadeSlideAnimation extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final double slideOffset;

  const FadeSlideAnimation({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1500),
    this.slideOffset = 0.2,
  });

  @override
  State<FadeSlideAnimation> createState() => _FadeSlideAnimationState();
}

class _FadeSlideAnimationState extends State<FadeSlideAnimation> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _slideAnimation = Tween<Offset>(
      begin: Offset(0, widget.slideOffset),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: widget.child,
      ),
    );
  }
}

// 2. Animated Progress Bar
class AnimatedProgressBar extends StatelessWidget {
  final double maxWidth;
  final Duration duration;
  final Color backgroundColor;
  final Color progressColor;

  const AnimatedProgressBar({
    super.key,
    required this.maxWidth,
    this.duration = const Duration(seconds: 3),
    required this.backgroundColor,
    required this.progressColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: maxWidth,
      height: 6,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: maxWidth * 0.45),
        duration: duration,
        curve: Curves.easeOut,
        builder: (context, value, child) {
          return Container(
            width: value,
            decoration: BoxDecoration(
              color: progressColor,
              borderRadius: BorderRadius.circular(10),
            ),
          );
        },
      ),
    );
  }
}