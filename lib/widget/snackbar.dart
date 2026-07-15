import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/utils/responsive_utils.dart';
import 'dart:ui';
import 'package:loading_animation_widget/loading_animation_widget.dart' ;

class CustomSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    SnackBarType type = SnackBarType.info,
    Duration duration = const Duration(seconds: 10),
    VoidCallback? onTap,
    String? actionLabel,
    VoidCallback? action,
    Color? foreground,
    Color? backgroundColor,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => _AnimatedSnackBar(
        message: message,
        type: type,
        duration: duration,
        onTap: onTap,
        actionLabel: actionLabel,
        action: action,
        foreground: foreground,
        backgroundColor: backgroundColor,
        onDismiss: () {
          overlayEntry.remove();
        },
      ),
    );

    overlay.insert(overlayEntry);

    // Auto dismiss after duration
    Future.delayed(duration, () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }
}

enum SnackBarType {
  success,
  error,
  warning,
  info,
  ai,
}

class _AnimatedSnackBar extends StatefulWidget {
  final String message;
  final SnackBarType type;
  final Duration duration;
  final VoidCallback? onTap;
  final String? actionLabel;
  final VoidCallback? action;
  final Color? foreground;
  final Color? backgroundColor;
  final VoidCallback onDismiss;

  const _AnimatedSnackBar({
    required this.message,
    required this.type,
    required this.duration,
    this.onTap,
    this.actionLabel,
    this.action,
    this.foreground,
    this.backgroundColor,
    required this.onDismiss,
  });

  @override
  State<_AnimatedSnackBar> createState() => _AnimatedSnackBarState();
}

class _AnimatedSnackBarState extends State<_AnimatedSnackBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    ));

    _controller.forward();

    // Auto dismiss animation
    Future.delayed(widget.duration - const Duration(milliseconds: 400), () {
      if (mounted) {
        _controller.reverse().then((_) {
          widget.onDismiss();
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  IconData _getIcon() {
    switch (widget.type) {
      case SnackBarType.success:
        return Icons.check_circle_outline;
      case SnackBarType.error:
        return Icons.error_outline;
      case SnackBarType.warning:
        return Icons.info_outline;
      case SnackBarType.info:
        return Icons.info_outline;
      case SnackBarType.ai:
        return Icons.smart_toy_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveUtils.isMobile(context);
    final bottomPadding = MediaQuery.of(context).padding.bottom + 20;
    final bg =
        widget.backgroundColor ?? Theme.of(context).cardColor;
    final Color adaptiveOnSurface = widget.foreground ??
        (bg.computeLuminance() > 0.5 ? const Color.fromARGB(255, 23, 23, 23) : const Color.fromARGB(255, 246, 246, 246));

    return Positioned(
      bottom: bottomPadding,
      left: isMobile ? 12 : 1000,
      right: isMobile ? 12 : 20,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: GestureDetector(
            onTap: () {
              widget.onTap?.call();
              _controller.reverse().then((_) {
                widget.onDismiss();
              });
            },
            onHorizontalDragEnd: (details) {
              if (details.primaryVelocity!.abs() > 500) {
                _controller.reverse().then((_) {
                  widget.onDismiss();
                });
              }
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(isMobile ? 10 : 16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 10 : 15,
                    vertical: isMobile ? 15 : 12,
                  ),
                  decoration: BoxDecoration(
                    color: bg.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(isMobile ? 10 : 16),
                    border: Border.all(
                      color: adaptiveOnSurface.withValues(alpha: 0.12),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 300),
                        builder: (context, value, child) {
                          return Transform.scale(
                            scale: value,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: adaptiveOnSurface.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: adaptiveOnSurface.withValues(alpha: 0.16),
                                ),
                              ),
                              child: Icon(
                                _getIcon(),
                                color: adaptiveOnSurface,
                                size: isMobile ? 25 : 22,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          widget.message,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: adaptiveOnSurface,
                            fontSize: isMobile ? 15 : 16,
                            shadows: [
                              Shadow(
                                  color: Colors.black.withValues(alpha: 0.6),
                                  blurRadius: 3),
                              Shadow(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  blurRadius: 2),
                            ],
                          ),
                        ),
                      ),
                      if (widget.type == SnackBarType.warning &&
                          widget.message == 'PDF saved to Downloads')
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(
                            Iconsax.eye,
                            color: adaptiveOnSurface,
                            size: 22,
                          ),
                        ),
                      if (widget.actionLabel != null && widget.action != null)
                        GestureDetector(
                          onTap: widget.action,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                            decoration: BoxDecoration(
                              color: adaptiveOnSurface.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: adaptiveOnSurface.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Text(
                              widget.actionLabel!,
                              style: TextStyle(
                                color: adaptiveOnSurface,
                                fontSize: 14,
                                fontFamily: 'Roboto',
                              ),
                            ),
                          ),
                        ),
                      if (widget.actionLabel == null && widget.action == null)

                      GestureDetector(
                        onTap: () {
                          _controller.reverse().then((_) {
                            widget.onDismiss();
                          });
                        },
                        child: LoadingAnimationWidget.dotsTriangle(
                          color: adaptiveOnSurface,
                          size: isMobile ? 20 : 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
