import 'package:flutter/material.dart';

class JumpingDotsLoader extends StatefulWidget {
  final Color primaryColor;
  final Color secondaryColor;
  final double dotSize;
  final double spacing;
  final Duration duration;

  const JumpingDotsLoader({
    super.key,
    this.primaryColor = const Color(0xFF006fc0),
    this.secondaryColor = const Color.fromARGB(255, 203, 203, 203),
    this.dotSize = 12,
    this.spacing = 8,
    this.duration = const Duration(milliseconds: 700),
  });

  @override
  State<JumpingDotsLoader> createState() => _JumpingDotsLoaderState();
}

class _JumpingDotsLoaderState extends State<JumpingDotsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..repeat();

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dots = [
      widget.primaryColor,
      widget.primaryColor,
      widget.primaryColor,
      widget.secondaryColor,
      widget.secondaryColor,
    ];

    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(dots.length, (index) {
            double t = (_controller.value + index * 0.16) % 1.0;
            double wave = Curves.easeInOut.transform(
              (1 - (2 * (t - 0.5).abs())).clamp(0.0, 1.0),
            );

            double scale = 0.82 + wave * 0.45;
            double opacity = 0.45 + wave * 0.55;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: widget.spacing / 2),
              child: Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: opacity,
                  child: Container(
                    width: widget.dotSize,
                    height: widget.dotSize,
                    decoration: BoxDecoration(
                      color: dots[index],
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
