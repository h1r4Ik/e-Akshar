import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/utils/responsive_utils.dart';
import 'dart:ui';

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
    bool showProgressBar = false,
  }) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration,
        ),
      );
      return;
    }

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
        showProgressBar: showProgressBar,
        onDismiss: () {
          if (overlayEntry.mounted) {
            overlayEntry.remove();
          }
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
  final bool showProgressBar;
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
    this.showProgressBar = false,
    required this.onDismiss,
  });

  @override
  State<_AnimatedSnackBar> createState() => _AnimatedSnackBarState();
}

class _AnimatedSnackBarState extends State<_AnimatedSnackBar>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  AnimationController? _progressController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    if (widget.showProgressBar) {
      _progressController = AnimationController(
        duration: widget.duration,
        vsync: this,
      );
      _progressController!.forward();
    }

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
    _progressController?.dispose();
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
              borderRadius: BorderRadius.circular(isMobile ? 40 : 16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: bg.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(isMobile ? 40 : 16),
                    border: Border.all(
                      color: adaptiveOnSurface.withValues(alpha: 0.12),
                      width: 1,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 15 : 18,
                          vertical: isMobile ? 15 : 15,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.message,
                                style:
                                    Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: adaptiveOnSurface,
                                  fontSize:  16,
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
                                    borderRadius: BorderRadius.circular(30),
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
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (widget.showProgressBar && _progressController != null)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: AnimatedBuilder(
                            animation: _progressController!,
                            builder: (context, child) {
                              return FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: _progressController!.value,
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(1),
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        Theme.of(context).primaryColor,
                                        Theme.of(context).colorScheme.secondary,
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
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
