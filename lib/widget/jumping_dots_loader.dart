import 'dart:math' as math;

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
    this.secondaryColor = const Color.fromARGB(255, 141, 222, 251),
    this.dotSize = 12,
    this.spacing = 8,
    this.duration = const Duration(milliseconds: 900),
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
      widget.secondaryColor,
      widget.primaryColor,
    ];

    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(dots.length, (index) {
            final phase = (_curve.value * math.pi * 2) + (index * math.pi / 3);
            final offsetY = -math.sin(phase) * (widget.dotSize * 0.5);
            final scale = 0.82 + (math.sin(phase + math.pi / 2) + 1) * 0.09;

            return Padding(
              padding: EdgeInsets.symmetric(horizontal: widget.spacing / 2),
              child: Transform.translate(
                offset: Offset(0, offsetY),
                child: Transform.scale(
                  scale: scale,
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