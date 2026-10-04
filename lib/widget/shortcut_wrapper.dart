import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/shortcut_provider.dart';
import 'package:e_akshar/providers/nav_provider.dart';
import 'package:e_akshar/services/shortcut_service.dart';

/// Wraps the desktop layout to capture keyboard events globally
/// and dispatch them to the appropriate navigation actions.
///
/// Ignores shortcuts when a text field is focused.
class DesktopShortcutWrapper extends StatefulWidget {
  final Widget child;

  const DesktopShortcutWrapper({super.key, required this.child});

  @override
  State<DesktopShortcutWrapper> createState() => _DesktopShortcutWrapperState();
}

class _DesktopShortcutWrapperState extends State<DesktopShortcutWrapper> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  /// Checks whether the primary focus is on a text input field
  bool _isTextFieldFocused() {
    final focus = FocusManager.instance.primaryFocus;
    if (focus == null) return false;

    // Walk up the widget tree from the focused node looking for EditableText
    BuildContext? ctx = focus.context;
    if (ctx == null) return false;

    bool foundEditable = false;
    ctx.visitAncestorElements((element) {
      if (element.widget is EditableText ||
          element.widget is TextField ||
          element.widget is TextFormField) {
        foundEditable = true;
        return false; // stop visiting
      }
      return true; // continue
    });
    return foundEditable;
  }

  void _handleKeyEvent(KeyEvent event) {
    // Only handle key-down events
    if (event is! KeyDownEvent) return;

    // Skip if a text field is focused
    if (_isTextFieldFocused()) return;

    // Skip modifier-only key presses
    if (event.logicalKey == LogicalKeyboardKey.altLeft ||
        event.logicalKey == LogicalKeyboardKey.altRight ||
        event.logicalKey == LogicalKeyboardKey.controlLeft ||
        event.logicalKey == LogicalKeyboardKey.controlRight ||
        event.logicalKey == LogicalKeyboardKey.shiftLeft ||
        event.logicalKey == LogicalKeyboardKey.shiftRight ||
        event.logicalKey == LogicalKeyboardKey.metaLeft ||
        event.logicalKey == LogicalKeyboardKey.metaRight) {
      return;
    }

    final shortcutProvider =
        Provider.of<ShortcutProvider>(context, listen: false);
    final navProvider = Provider.of<NavProvider>(context, listen: false);

    if (!shortcutProvider.isReady) return;

    final modifier = ShortcutProvider.getModifierFromEvent(event);
    final binding = shortcutProvider.findBinding(event.logicalKey, modifier);

    if (binding == null) return;

    _executeAction(binding.action, navProvider);
  }

  void _executeAction(ShortcutAction action, NavProvider navProvider) {
    switch  (action) {
      // Navigation — dropdown toggles
      case ShortcutAction.openAccountsInfo:
        navProvider.toggleDropdown(0, isMainDropdown: true);
        break;
      case ShortcutAction.openGroups:
        // Ensure Accounts Info is expanded first, then toggle Groups
        if (!navProvider.isDropdownExpanded(0)) {
          navProvider.toggleDropdown(0, isMainDropdown: true);
        }
        navProvider.toggleDropdown(1, isMainDropdown: false);
        break;
      case ShortcutAction.openLedgers:
        if (!navProvider.isDropdownExpanded(0)) {
          navProvider.toggleDropdown(0, isMainDropdown: true);
        }
        navProvider.toggleDropdown(2, isMainDropdown: false);
        break;
      case ShortcutAction.openBilling:
        navProvider.toggleDropdown(4, isMainDropdown: true);
        break;

      // Accounts — direct navigation
      case ShortcutAction.openSingleGroup:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(4);
        break;
      case ShortcutAction.openMultipleGroups:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(5);
        break;
      case ShortcutAction.openSingleLedger:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(8);
        break;
      case ShortcutAction.openMultipleLedgers:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(9);
        break;

      // Voucher management
      case ShortcutAction.openVoucherTypes:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(10);
        break;
      case ShortcutAction.openCreateVoucher:
        // Toggle create dropdown under billing
        if (!navProvider.isDropdownExpanded(4)) {
          navProvider.toggleDropdown(4, isMainDropdown: true);
        }
        navProvider.toggleDropdown(6, isMainDropdown: false);
        break;
      case ShortcutAction.openDisplayVoucher:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(7);
        break;

      // Quick voucher creation (F-keys)
      case ShortcutAction.openSalesVoucher:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(16);
        break;
      case ShortcutAction.openReceiptVoucher:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(17);
        break;
      case ShortcutAction.openPaymentVoucher:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(18);
        break;
      case ShortcutAction.openPurchaseVoucher:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(19);
        break;
      case ShortcutAction.openCreditNote:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(20);
        break;
      case ShortcutAction.openDebitNote:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(21);
        break;

      // Other navigation
      case ShortcutAction.openAccountBooks:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(12);
        break;
      case ShortcutAction.openProfile:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(13);
        break;
      case ShortcutAction.openSettings:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(14);
        break;
      case ShortcutAction.openNotifications:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(22);
        break;
      case ShortcutAction.openManageAccounts:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(30);
        break;

      // System
      case ShortcutAction.openShortcuts:
        navProvider.closeAllDropdowns();
        navProvider.setIndex(15);
        break;
      case ShortcutAction.goBack:
        // Navigate back to default (Display Vouchers)
        navProvider.closeAllDropdowns();
        navProvider.setIndex(7);
        break;

      // In-screen Form Actions (handled locally by individual screens if focused, or no-op at top wrapper level)
      case ShortcutAction.save:
      case ShortcutAction.delete:
      case ShortcutAction.update:
      case ShortcutAction.edit:
      case ShortcutAction.attach:
      case ShortcutAction.upload:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: widget.child,
    );
  }
}
