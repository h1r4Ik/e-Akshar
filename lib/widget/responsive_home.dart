import 'package:flutter/material.dart';
import 'package:e_akshar/pages/home.dart';
import 'package:e_akshar/widget/desktop_home.dart';

/// ResponsiveHome widget that displays the appropriate home screen
/// based on device type (mobile, tablet, desktop)
class ResponsiveHome extends StatelessWidget {
  const ResponsiveHome({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Mobile: width < 600dp
        // Tablet: width 600dp - 1024dp
        // Desktop: width > 1024dp

        if (constraints.maxWidth < 600) {
          // Mobile layout - use Home widget
          return const Home();
        } else if (constraints.maxWidth < 1024) {
          // Tablet layout - use Home widget with adjusted padding
          return const _TabletHome();
        } else {
          // Desktop layout - use DesktopHome widget
          return const DesktopHome();
        }
      },
    );
  }
}

/// Tablet-optimized version of Home
class _TabletHome extends StatefulWidget {
  const _TabletHome();

  @override
  State<_TabletHome> createState() => _TabletHomeState();
}

class _TabletHomeState extends State<_TabletHome> {
  @override
  Widget build(BuildContext context) {
    // For tablet, we can use the Home widget with some adjustments
    // This provides a good middle ground between mobile and desktop
    return const Home();
  }
}
