import 'package:flutter/material.dart';

/// Represents a single action item or divider inside [CustomModalBottomSheet].
class BottomSheetAction {
  final IconData? icon;
  final String? title;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconColor;
  final bool isDivider;

  BottomSheetAction({
    this.icon,
    this.title,
    this.onTap,
    this.trailing,
    this.iconColor,
    this.isDivider = false,
  });
}

/// A modern, customizable Bottom Sheet Modal component matching Google Material 3 / Android Drive design.
class CustomModalBottomSheet extends StatelessWidget {
  final String title;
  final Widget? leadingHeader;
  final List<BottomSheetAction> actions;
  final String? subtitle;

  const CustomModalBottomSheet({
    super.key,
    required this.title,
    this.leadingHeader,
    required this.actions,
    this.subtitle,
  });

  /// Helper static method to show the modern Bottom Sheet modal
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    Widget? leadingHeader,
    required List<BottomSheetAction> actions,
    String? subtitle,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (context) => CustomModalBottomSheet(
        title: title,
        leadingHeader: leadingHeader,
        actions: actions,
        subtitle: subtitle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bgColor = colorScheme.surfaceContainerLow;
    final textColor = colorScheme.onSurface;
    final iconColor = colorScheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
      ),
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top drag handle pill bar
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Header Title + Icon
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  if (leadingHeader != null) ...[
                    leadingHeader!,
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Action Items List
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: actions.map((action) {
                    if (action.isDivider) {
                      return Divider(
                        height: 24,
                        thickness: 1,
                        color: colorScheme.outlineVariant,
                        indent: 16,
                        endIndent: 16,
                      );
                    }

                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                          action.onTap?.call();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 14),
                          child: Row(
                            children: [
                              if (action.icon != null) ...[
                                Icon(
                                  action.icon,
                                  size: 22,
                                  color: action.iconColor ?? iconColor,
                                ),
                                const SizedBox(width: 20),
                              ],
                              Expanded(
                                child: Text(
                                  action.title ?? '',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w400,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              if (action.trailing != null) action.trailing!,
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
