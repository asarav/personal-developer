import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/themes.dart';

class GlitchAnimation extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final bool isTriggered;

  const GlitchAnimation({
    super.key,
    required this.child,
    this.duration = glitchAnimationDuration,
    this.isTriggered = false,
  });

  @override
  State<GlitchAnimation> createState() => _GlitchAnimationState();
}

class _GlitchAnimationState extends State<GlitchAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _offsetAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );

    _offsetAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -4.0), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 4.0), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 4.0, end: -2.0), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -2.0, end: 0.0), weight: 25),
    ]).animate(_controller);

    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.7), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 0.7, end: 1.0), weight: 50),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(GlitchAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isTriggered && !oldWidget.isTriggered) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_offsetAnimation.value, _offsetAnimation.value * 0.5),
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: Stack(
              children: [
                // Original child
                child ?? const SizedBox.shrink(),
                // Red glitch layer
                if (_controller.isAnimating && child != null)
                  Opacity(
                    opacity: 0.3 * (1 - _controller.value),
                    child: Transform.translate(
                      offset: Offset(2.0, 0),
                      child: ShaderMask(
                        shaderCallback: (bounds) {
                          return LinearGradient(
                            colors: [AppColors.glitchPurple, Colors.transparent],
                          ).createShader(bounds);
                        },
                        child: child,
                      ),
                    ),
                  ),
                // Blue glitch layer
                if (_controller.isAnimating && child != null)
                  Opacity(
                    opacity: 0.3 * _controller.value,
                    child: Transform.translate(
                      offset: Offset(-2.0, 0),
                      child: ShaderMask(
                        shaderCallback: (bounds) {
                          return LinearGradient(
                            colors: [Colors.transparent, AppColors.inceptionBlue],
                          ).createShader(bounds);
                        },
                        child: child,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
