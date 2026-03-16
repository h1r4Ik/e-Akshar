import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/utils/responsive_utils.dart';

class CustomSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    SnackBarType type = SnackBarType.info,
    Duration duration = const Duration(seconds: 5),
    VoidCallback? onTap,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => _AnimatedSnackBar(
        message: message,
        type: type,
        duration: duration,
        onTap: onTap,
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
  final VoidCallback onDismiss;

  const _AnimatedSnackBar({
    required this.message,
    required this.type,
    required this.duration,
    this.onTap,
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

  Color _getBackgroundColor() {
    switch (widget.type) {
      case SnackBarType.success:
        return const Color.fromARGB(255, 206, 211, 217);
      case SnackBarType.error:
        return const Color.fromARGB(255, 206, 211, 217);
      case SnackBarType.warning:
        return const Color.fromARGB(255, 206, 211, 217);
      case SnackBarType.info:
        return const Color.fromARGB(255, 206, 211, 217); // Your app theme color
        case SnackBarType.ai:
        return const  Color(0xFF8DC6FB);
    }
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
    final screenWidth = MediaQuery.of(context).size.width;
    final bottomPadding = MediaQuery.of(context).padding.bottom + 20;

    return Positioned(
      bottom: bottomPadding,
      left: isMobile ? 12 : 1000,
      right: isMobile ? 12 : 20,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: const Color.fromARGB(255, 0, 0, 0),
            borderRadius: isMobile? BorderRadius.circular(50): BorderRadius.circular(16),
            child: GestureDetector(
              onTap: () {
                widget.onTap?.call();
                _controller.reverse().then((_) {
                  widget.onDismiss();
                });
              },
              onHorizontalDragEnd: (details) {
                // Swipe to dismiss
                if (details.primaryVelocity!.abs() > 500) {
                  _controller.reverse().then((_) {
                    widget.onDismiss();
                  });
                }
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 12 : 15,
                  vertical: isMobile ? 20 : 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _getBackgroundColor(),
                      _getBackgroundColor().withOpacity(1),
                    ],
                  ),
             borderRadius: isMobile? BorderRadius.circular(50): BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromARGB(106, 0, 0, 0),
                      blurRadius: 10,
                      spreadRadius: 3,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color:
                        const Color.fromARGB(255, 27, 27, 27).withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    // Icon with animation
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 600),
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(255, 255, 255, 255)
                                  .withOpacity(0.8),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _getIcon(),
                              color: const Color.fromARGB(255, 16, 18, 37),
                              size: isMobile ? 25 : 22,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 16),
                    // Message
                    Expanded(
                      child: Text(
                        widget.message,
                        style: TextStyle(
                          color: const Color.fromARGB(255, 16, 18, 37),
                          fontSize: isMobile ? 15 : 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    if (SnackBarType == SnackBarType.warning &&
                        widget.message == 'PDF saved to Downloads')
                      Expanded(
                        child: Icon(
                          Iconsax.eye,
                          color: const Color.fromARGB(255, 16, 18, 37),
                          size: 22,
                        ),
                      ),

                    // Close button
                    GestureDetector(
                      onTap: () {
                        _controller.reverse().then((_) {
                          widget.onDismiss();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(255, 255, 255, 255)
                              .withOpacity(0.8),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close,
                          color: const Color.fromARGB(255, 16, 18, 37),
                          size: isMobile ? 20 : 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
