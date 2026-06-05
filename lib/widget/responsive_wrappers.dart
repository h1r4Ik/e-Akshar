import 'package:flutter/material.dart';
import 'package:e_akshar/pages/vouchers.dart' as vouchers_page;

/// Responsive wrapper for Vouchers/Vouchers page
class ResponsiveVouchersPage extends StatelessWidget {
  const ResponsiveVouchersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // For all device types, use the existing Vouchers widget
        // It will handle its own responsive layout based on MediaQuery
        return const vouchers_page.Vouchers();
      },
    );
  }
}
