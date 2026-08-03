import 'package:flutter/material.dart';

class ShimmerSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry? margin;
  final Color? baseColor;
  final Color? highlightColor;

  const ShimmerSkeleton.rect({
    Key? key,
    this.width = double.infinity,
    this.height = 12.0,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.margin,
    this.baseColor,
    this.highlightColor,
  }) : super(key: key);

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.baseColor ?? Theme.of(context).cardColor;
    final highlight = widget.highlightColor ??
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return Container(
          margin: widget.margin,
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            color: base,
          ),
          child: ShaderMask(
            shaderCallback: (rect) {
              final shimmerWidth = rect.width / 2;
              final dx = (_ctrl.value * (rect.width + shimmerWidth)) -
                  shimmerWidth;
              return LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  base,
                  highlight,
                  base,
                ],
                stops: const [0.0, 0.5, 1.0],
                transform: _SlidingGradientTransform(dx: dx),
              ).createShader(rect);
            },
            blendMode: BlendMode.srcATop,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
              color: Colors.white.withAlpha(100),
              ),
              width: widget.width,
              height: widget.height,
            ),
          ),
        );
      },
    );
  }
}


class _SlidingGradientTransform extends GradientTransform {
  final double dx;

  _SlidingGradientTransform({required this.dx});

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(dx, 0.0, 0.0);
  }
}

class ShimmerCircle extends StatefulWidget {
  final double size;
  final Color? baseColor;
  final Color? highlightColor;

  const ShimmerCircle({
    Key? key,
    this.size = 48,
    this.baseColor,
    this.highlightColor,
  }) : super(key: key);

  @override
  State<ShimmerCircle> createState() => _ShimmerCircleState();
}

class _ShimmerCircleState extends State<ShimmerCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.baseColor ?? Theme.of(context).cardColor;
    final highlight = widget.highlightColor ??
        Theme.of(context).colorScheme.surface.withValues(alpha: 0.6);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: base,
          ),
          child: ShaderMask(
            shaderCallback: (rect) {
              final shimmerWidth = rect.width / 2;
              final dx = (_ctrl.value * (rect.width + shimmerWidth)) -
                  shimmerWidth;
              return LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [base, highlight, base],
                stops: const [0.0, 0.5, 1.0],
                transform: _SlidingGradientTransform(dx: dx),
              ).createShader(rect);
            },
            blendMode: BlendMode.srcATop,
            child: Container(color: Colors.white),
          ),
        );
      },
    );
  }
}

class ShimmerParagraph extends StatelessWidget {
  final int lines;
  final double lineHeight;
  final double spacing;
  final Color? baseColor;

  const ShimmerParagraph({
    Key? key,
    this.lines = 3,
    this.lineHeight = 10,
    this.spacing = 8,
    this.baseColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(lines, (i) {
        final widthFactor = i == lines - 1 ? 0.6 : 1.0 - (i * 0.05);
        return Padding(
          padding: EdgeInsets.only(bottom: i == lines - 1 ? 0 : spacing),
          child: ShimmerSkeleton.rect(
            height: lineHeight,
            width: double.infinity * widthFactor,
            margin: EdgeInsets.zero,
            borderRadius: BorderRadius.circular(6),
            baseColor: baseColor,
          ),
        );
      }),
    );
  }
}

class ShimmerCard extends StatelessWidget {
  final double height;
  final EdgeInsetsGeometry? margin;
  final Color? baseColor;

  const ShimmerCard({
    Key? key,
    this.height = 84,
    this.margin,
    this.baseColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final cardPadding = const EdgeInsets.symmetric(horizontal: 10, vertical: 20);
    return Padding(
      padding: margin ?? const EdgeInsets.symmetric(),
      child: Material(
        elevation: 2,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: cardPadding,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor.withAlpha(20))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerSkeleton.rect(height: 16,width: 130),
                    const SizedBox(height: 12),
                    ShimmerSkeleton.rect(height: 13,width: 100),
                    const SizedBox(height: 8),
                    ShimmerSkeleton.rect(height: 12, width: 80),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: const [
                  SizedBox(width: 40, child: ShimmerSkeleton.rect(height: 11)),
                  SizedBox(height: 8),
                  SizedBox(width: 90, child: ShimmerSkeleton.rect(height: 15)),
                   SizedBox(height: 8),
                  SizedBox(width: 120, child: ShimmerSkeleton.rect(height: 10)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShimmerAccountCard extends StatelessWidget {
  final double height;
  final EdgeInsetsGeometry? margin;
  final Color? baseColor;

  const ShimmerAccountCard({
    Key? key,
    this.height = 0,
    this.margin,
    this.baseColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final cardPadding = const EdgeInsets.symmetric(horizontal: 10, vertical: 20);
    return Padding(
      padding: margin ?? const EdgeInsets.symmetric(),
      child: Material(
        elevation: 2,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: cardPadding,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor.withAlpha(20))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerSkeleton.rect(height: 16,width: 130),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ShimmerSkeleton.rect(height: 13,width: 100),
                        const SizedBox(width:4),
                        ShimmerSkeleton.rect(height: 13,width: 20),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ShimmerSkeleton.rect(height: 12, width: 170),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: const [
                  SizedBox(width: 40, child: ShimmerSkeleton.rect(height: 11)),
                  SizedBox(height: 8),
                  SizedBox(width: 100, child: ShimmerSkeleton.rect(height: 15)),
                   SizedBox(height: 8),
                  SizedBox(width: 80, child: ShimmerSkeleton.rect(height: 10)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
