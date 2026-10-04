import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/providers/shortcut_provider.dart';
import 'package:e_akshar/services/shortcut_service.dart';
import 'package:e_akshar/widget/snackbar.dart';

/// Screen that displays all keyboard shortcuts grouped by category,
/// and allows the user to customize them.
class ShortcutsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const ShortcutsScreen({super.key, this.onBack});

  @override
  State<ShortcutsScreen> createState() => _ShortcutsScreenState();
}

class _ShortcutsScreenState extends State<ShortcutsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShortcutProvider>();
    final bindingsByCategory = provider.bindingsByCategory;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          'Keyboard Shortcuts',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
        ),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: widget.onBack,
              )
            : null,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: TextButton.icon(
              onPressed: () => _confirmResetDefaults(context, provider),
              icon: Icon(
                Iconsax.refresh,
                size: 18,
                color: Theme.of(context).colorScheme.error,
              ),
              label: Text(
                'Reset All',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tip banner
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .secondary
                      .withAlpha(isDark ? 30 : 20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context)
                        .colorScheme
                        .secondary
                        .withAlpha(isDark ? 80 : 60),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Iconsax.info_circle,
                      size: 20,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Click the edit icon to change any shortcut. '
                        'Duplicates are not allowed — each key combination must be unique.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.color
                                  ?.withAlpha(180),
                            ),
                      ),
                    ),
                  ],
                ),
              ),

              // Category sections
              for (final category in provider.categoryOrder)
                if (bindingsByCategory.containsKey(category))
                  _buildCategorySection(
                    context,
                    category,
                    bindingsByCategory[category]!,
                    provider,
                    isDark,
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySection(
    BuildContext context,
    String category,
    List<ShortcutBinding> bindings,
    ShortcutProvider provider,
    bool isDark,
  ) {
    IconData categoryIcon;
    switch (category) {
      case 'Navigation':
        categoryIcon = Iconsax.menu;
        break;
      case 'Accounts':
        categoryIcon = Iconsax.calculator;
        break;
      case 'Vouchers':
        categoryIcon = Iconsax.money_add;
        break;
      case 'Quick Create':
        categoryIcon = Iconsax.flash;
        break;
      case 'System':
        categoryIcon = Iconsax.setting_2;
        break;
      default:
        categoryIcon = Iconsax.category;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category header
          Row(
            children: [
              Icon(
                categoryIcon,
                size: 18,
                color: Theme.of(context).colorScheme.secondary,
              ),
              const SizedBox(width: 8),
              Text(
                category,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.secondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Bindings card
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withAlpha(10)
                    : Colors.black.withAlpha(10),
              ),
            ),
            child: Column(
              children: [
                for (int i = 0; i < bindings.length; i++) ...[
                  _buildShortcutRow(context, bindings[i], provider, isDark),
                  if (i < bindings.length - 1)
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: Theme.of(context)
                          .dividerColor
                          .withValues(alpha: 0.08),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutRow(
    BuildContext context,
    ShortcutBinding binding,
    ShortcutProvider provider,
    bool isDark,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _showEditDialog(context, binding, provider),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Action label
            Expanded(
              child: Text(
                binding.label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                      fontSize: 14,
                    ),
              ),
            ),

            // Key badge
            _ShortcutKeyBadge(
              displayString: binding.displayString,
              isDark: isDark,
            ),

            const SizedBox(width: 8),

            // Edit icon
            Icon(
              Iconsax.edit_2,
              size: 16,
              color: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.color
                  ?.withAlpha(100),
            ),
          ],
        ),
      ),
    );
  }

  /// Opens a dialog that captures a new key combination
  Future<void> _showEditDialog(
    BuildContext context,
    ShortcutBinding binding,
    ShortcutProvider provider,
  ) async {
    LogicalKeyboardKey? capturedKey;
    ShortcutModifier? capturedModifier;
    String? conflictError;
    bool waiting = true;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                'Edit Shortcut',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
              ),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      binding.label,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color:
                                Theme.of(context).textTheme.bodySmall?.color,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Current: ${binding.displayString}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.color
                                ?.withAlpha(120),
                          ),
                    ),
                    const SizedBox(height: 20),

                    // Key capture area
                    KeyboardListener(
                      focusNode: FocusNode()..requestFocus(),
                      autofocus: true,
                      onKeyEvent: (event) {
                        if (event is! KeyDownEvent) return;

                        // Ignore modifier-only presses
                        if (event.logicalKey == LogicalKeyboardKey.altLeft ||
                            event.logicalKey == LogicalKeyboardKey.altRight ||
                            event.logicalKey ==
                                LogicalKeyboardKey.controlLeft ||
                            event.logicalKey ==
                                LogicalKeyboardKey.controlRight ||
                            event.logicalKey == LogicalKeyboardKey.shiftLeft ||
                            event.logicalKey ==
                                LogicalKeyboardKey.shiftRight ||
                            event.logicalKey == LogicalKeyboardKey.metaLeft ||
                            event.logicalKey ==
                                LogicalKeyboardKey.metaRight) {
                          return;
                        }

                        final modifier =
                            ShortcutProvider.getModifierFromEvent(event);

                        // Check for conflict
                        final conflict = provider.getConflict(
                          event.logicalKey,
                          modifier,
                          excludeAction: binding.action,
                        );

                        setDialogState(() {
                          capturedKey = event.logicalKey;
                          capturedModifier = modifier;
                          waiting = false;
                          conflictError = conflict != null
                              ? 'Already assigned to "${conflict.label}"'
                              : null;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 24),
                        decoration: BoxDecoration(
                          color: conflictError != null
                              ? Theme.of(context)
                                  .colorScheme
                                  .error
                                  .withAlpha(20)
                              : (waiting
                                  ? Theme.of(context)
                                      .colorScheme
                                      .secondary
                                      .withAlpha(15)
                                  : Theme.of(context)
                                      .colorScheme
                                      .secondary
                                      .withAlpha(30)),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: conflictError != null
                                ? Theme.of(context)
                                    .colorScheme
                                    .error
                                    .withAlpha(100)
                                : Theme.of(context)
                                    .colorScheme
                                    .secondary
                                    .withAlpha(waiting ? 40 : 100),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            if (waiting) ...[
                              Icon(
                                Iconsax.keyboard,
                                size: 28,
                                color: Theme.of(context)
                                    .colorScheme
                                    .secondary
                                    .withAlpha(150),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Press any key combination...',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.color
                                          ?.withAlpha(150),
                                    ),
                              ),
                            ] else ...[
                              _ShortcutKeyBadge(
                                displayString:
                                    _buildDisplayString(capturedKey!, capturedModifier!),
                                isDark: Theme.of(context).brightness ==
                                    Brightness.dark,
                                large: true,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Error message
                    if (conflictError != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 16,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              conflictError!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.color
                          ?.withAlpha(150),
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: (capturedKey != null && conflictError == null)
                      ? () async {
                          final error = await provider.updateBinding(
                            binding.action,
                            capturedKey!,
                            capturedModifier!,
                          );
                          if (!ctx.mounted) return;
                          if (error != null) {
                            setDialogState(() {
                              conflictError = error;
                            });
                          } else {
                            Navigator.pop(dialogContext);
                            if (context.mounted) {
                              CustomSnackBar.show(
                                context,
                                message:
                                    'Shortcut updated for "${binding.label}"',
                                type: SnackBarType.success,
                              );
                            }
                          }
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        Theme.of(context).colorScheme.secondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _buildDisplayString(LogicalKeyboardKey key, ShortcutModifier modifier) {
    final keyLabel = _friendlyKeyLabel(key);
    switch (modifier) {
      case ShortcutModifier.alt:
        return 'Alt + $keyLabel';
      case ShortcutModifier.ctrl:
        return 'Ctrl + $keyLabel';
      case ShortcutModifier.ctrlAlt:
        return 'Ctrl + Alt + $keyLabel';
      case ShortcutModifier.none:
        return keyLabel;
    }
  }

  String _friendlyKeyLabel(LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.f1) return 'F1';
    if (key == LogicalKeyboardKey.f2) return 'F2';
    if (key == LogicalKeyboardKey.f3) return 'F3';
    if (key == LogicalKeyboardKey.f4) return 'F4';
    if (key == LogicalKeyboardKey.f5) return 'F5';
    if (key == LogicalKeyboardKey.f6) return 'F6';
    if (key == LogicalKeyboardKey.f7) return 'F7';
    if (key == LogicalKeyboardKey.f8) return 'F8';
    if (key == LogicalKeyboardKey.f9) return 'F9';
    if (key == LogicalKeyboardKey.f10) return 'F10';
    if (key == LogicalKeyboardKey.f11) return 'F11';
    if (key == LogicalKeyboardKey.f12) return 'F12';
    if (key == LogicalKeyboardKey.escape) return 'Esc';
    if (key == LogicalKeyboardKey.slash) return '/';
    if (key == LogicalKeyboardKey.question) return '?';
    final label = key.keyLabel;
    if (label.length == 1) return label.toUpperCase();
    return label;
  }

  Future<void> _confirmResetDefaults(
    BuildContext context,
    ShortcutProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Reset All Shortcuts?',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
        ),
        content: Text(
          'This will restore all keyboard shortcuts to their default values. '
          'Any custom shortcuts you have set will be lost.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.color
                    ?.withAlpha(180),
              ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.color
                    ?.withAlpha(150),
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.resetToDefaults();
      if (context.mounted) {
        CustomSnackBar.show(
          context,
          message: 'All shortcuts restored to defaults',
          type: SnackBarType.success,
        );
      }
    }
  }
}

/// Beautiful key badge widget that displays a shortcut key combination
class _ShortcutKeyBadge extends StatelessWidget {
  final String displayString;
  final bool isDark;
  final bool large;

  const _ShortcutKeyBadge({
    required this.displayString,
    required this.isDark,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    // Split by " + " to render each key part separately
    final parts = displayString.split(' + ');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < parts.length; i++) ...[
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: large ? 12 : 8,
              vertical: large ? 6 : 4,
            ),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withAlpha(15)
                  : Colors.black.withAlpha(8),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isDark
                    ? Colors.white.withAlpha(30)
                    : Colors.black.withAlpha(20),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(isDark ? 40 : 10),
                  offset: const Offset(0, 1),
                  blurRadius: 2,
                ),
              ],
            ),
            child: Text(
              parts[i],
              style: TextStyle(
                fontSize: large ? 16 : 12,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
                color: Theme.of(context).colorScheme.secondary,
                letterSpacing: 0.5,
              ),
            ),
          ),
          if (i < parts.length - 1)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: large ? 6 : 3),
              child: Text(
                '+',
                style: TextStyle(
                  fontSize: large ? 14 : 11,
                  color: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.color
                      ?.withAlpha(100),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ],
    );
  }
}
