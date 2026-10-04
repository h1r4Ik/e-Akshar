import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// All possible shortcut actions in the app
enum ShortcutAction {
  // Navigation - dropdowns
  openAccountsInfo,
  openGroups,
  openLedgers,
  openBilling,

  // Accounts
  openSingleGroup,
  openMultipleGroups,
  openSingleLedger,
  openMultipleLedgers,

  // Voucher management
  openVoucherTypes,
  openCreateVoucher,
  openDisplayVoucher,

  // Quick voucher creation
  openSalesVoucher,
  openReceiptVoucher,
  openPaymentVoucher,
  openPurchaseVoucher,
  openCreditNote,
  openDebitNote,

  // Other navigation
  openAccountBooks,
  openProfile,
  openSettings,
  openNotifications,
  openManageAccounts,

  // System
  openShortcuts,
  goBack,

  // In-Screen Form Actions
  save,
  delete,
  update,
  edit,
  attach,
  upload,
}

/// Modifier key type for a shortcut
enum ShortcutModifier {
  none,
  alt,
  ctrl,
  ctrlAlt,
}

/// A single shortcut binding: action → key combination
class ShortcutBinding {
  final ShortcutAction action;
  final String label;
  final String category;
  LogicalKeyboardKey key;
  ShortcutModifier modifier;

  ShortcutBinding({
    required this.action,
    required this.label,
    required this.category,
    required this.key,
    required this.modifier,
  });

  /// Human-readable display string for the shortcut (e.g., "Alt + A", "F5")
  String get displayString {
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

  /// Unique combo identifier for duplicate checking
  String get comboId => '${modifier.index}_${key.keyId}';

  /// Convert to JSON-serializable map
  Map<String, dynamic> toJson() => {
        'action': action.name,
        'keyId': key.keyId,
        'modifier': modifier.index,
      };

  /// Create from JSON map (returns null if invalid)
  static ShortcutBinding? fromJson(
    Map<String, dynamic> json,
    ShortcutBinding defaultBinding,
  ) {
    try {
      final keyId = json['keyId'] as int;
      final modifierIndex = json['modifier'] as int;
      final resolvedKey = LogicalKeyboardKey.findKeyByKeyId(keyId);
      if (resolvedKey == null) return null;

      return ShortcutBinding(
        action: defaultBinding.action,
        label: defaultBinding.label,
        category: defaultBinding.category,
        key: resolvedKey,
        modifier: ShortcutModifier.values[modifierIndex],
      );
    } catch (_) {
      return null;
    }
  }

  /// Get a friendly label for common keys
  static String _friendlyKeyLabel(LogicalKeyboardKey key) {
    // Function keys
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
    if (key == LogicalKeyboardKey.delete) return 'Delete';
    if (key == LogicalKeyboardKey.slash) return '/';
    if (key == LogicalKeyboardKey.question) return '?';

    // For letter keys, return the uppercase label
    final label = key.keyLabel;
    if (label.length == 1) return label.toUpperCase();
    return label;
  }
}

/// Central service that manages all keyboard shortcuts
class ShortcutService {
  static const String _prefsKey = 'keyboard_shortcuts_v1';

  static final ShortcutService _instance = ShortcutService._internal();
  factory ShortcutService() => _instance;
  ShortcutService._internal();

  /// Current active bindings
  late Map<ShortcutAction, ShortcutBinding> _bindings;

  /// Whether the service has been initialized
  bool _initialized = false;

  bool get isInitialized => _initialized;

  /// Get all bindings
  Map<ShortcutAction, ShortcutBinding> get bindings =>
      Map.unmodifiable(_bindings);

  /// Get bindings grouped by category
  Map<String, List<ShortcutBinding>> get bindingsByCategory {
    final map = <String, List<ShortcutBinding>>{};
    for (final binding in _bindings.values) {
      map.putIfAbsent(binding.category, () => []).add(binding);
    }
    return map;
  }

  /// Get the category display order
  static const List<String> categoryOrder = [
    'Navigation',
    'Accounts',
    'Vouchers',
    'Quick Create',
    'Actions',
    'System',
  ];

  /// Initialize the service — must be called at app startup
  Future<void> init() async {
    if (_initialized) return;
    _bindings = _buildDefaults();
    await _loadFromPrefs();
    _initialized = true;
  }

  /// Find binding for a given key event
  ShortcutBinding? findBinding(LogicalKeyboardKey key, ShortcutModifier modifier) {
    for (final binding in _bindings.values) {
      if (binding.key == key && binding.modifier == modifier) {
        return binding;
      }
    }
    return null;
  }

  /// Check if a key combination is already taken by another action
  /// Returns the conflicting binding, or null if the combo is free
  ShortcutBinding? getConflict(
    LogicalKeyboardKey key,
    ShortcutModifier modifier, {
    ShortcutAction? excludeAction,
  }) {
    final comboId = '${modifier.index}_${key.keyId}';
    for (final binding in _bindings.values) {
      if (binding.action == excludeAction) continue;
      if (binding.comboId == comboId) return binding;
    }
    return null;
  }

  /// Update a shortcut binding. Returns error message if conflict, null on success.
  Future<String?> updateBinding(
    ShortcutAction action,
    LogicalKeyboardKey newKey,
    ShortcutModifier newModifier,
  ) async {
    final conflict = getConflict(newKey, newModifier, excludeAction: action);
    if (conflict != null) {
      return 'This shortcut is already assigned to "${conflict.label}"';
    }

    final binding = _bindings[action];
    if (binding == null) return 'Unknown action';

    binding.key = newKey;
    binding.modifier = newModifier;
    await _saveToPrefs();
    return null;
  }

  /// Reset all bindings to factory defaults
  Future<void> resetToDefaults() async {
    _bindings = _buildDefaults();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }

  /// Persist current bindings
  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, dynamic>{};
    for (final entry in _bindings.entries) {
      map[entry.key.name] = entry.value.toJson();
    }
    await prefs.setString(_prefsKey, jsonEncode(map));
  }

  /// Load custom bindings from prefs (falls back to defaults for missing/invalid entries)
  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_prefsKey);
    if (jsonStr == null) return;

    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      final defaults = _buildDefaults();

      for (final entry in map.entries) {
        final actionName = entry.key;
        final action = ShortcutAction.values.firstWhere(
          (a) => a.name == actionName,
          orElse: () => ShortcutAction.goBack,
        );

        if (action.name != actionName) continue; // skip unknown actions

        final defaultBinding = defaults[action];
        if (defaultBinding == null) continue;

        final restored = ShortcutBinding.fromJson(
          entry.value as Map<String, dynamic>,
          defaultBinding,
        );
        if (restored != null) {
          _bindings[action] = restored;
        }
      }
    } catch (_) {
      // If parsing fails, keep defaults
    }
  }

  /// Build the default Tally-inspired shortcut map
  Map<ShortcutAction, ShortcutBinding> _buildDefaults() {
    return {
      // Navigation
      ShortcutAction.openAccountsInfo: ShortcutBinding(
        action: ShortcutAction.openAccountsInfo,
        label: 'Accounts Info',
        category: 'Navigation',
        key: LogicalKeyboardKey.keyA,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openBilling: ShortcutBinding(
        action: ShortcutAction.openBilling,
        label: 'Ac. Vouchers',
        category: 'Navigation',
        key: LogicalKeyboardKey.keyV,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openAccountBooks: ShortcutBinding(
        action: ShortcutAction.openAccountBooks,
        label: 'Account Books',
        category: 'Navigation',
        key: LogicalKeyboardKey.keyB,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openProfile: ShortcutBinding(
        action: ShortcutAction.openProfile,
        label: 'Profile',
        category: 'Navigation',
        key: LogicalKeyboardKey.keyP,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openSettings: ShortcutBinding(
        action: ShortcutAction.openSettings,
        label: 'Settings',
        category: 'Navigation',
        key: LogicalKeyboardKey.keyE,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openNotifications: ShortcutBinding(
        action: ShortcutAction.openNotifications,
        label: 'Notifications',
        category: 'Navigation',
        key: LogicalKeyboardKey.keyN,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openManageAccounts: ShortcutBinding(
        action: ShortcutAction.openManageAccounts,
        label: 'Manage Accounts',
        category: 'Navigation',
        key: LogicalKeyboardKey.keyK,
        modifier: ShortcutModifier.alt,
      ),

      // Accounts
      ShortcutAction.openGroups: ShortcutBinding(
        action: ShortcutAction.openGroups,
        label: 'Groups',
        category: 'Accounts',
        key: LogicalKeyboardKey.keyG,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openLedgers: ShortcutBinding(
        action: ShortcutAction.openLedgers,
        label: 'Ledgers',
        category: 'Accounts',
        key: LogicalKeyboardKey.keyL,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openSingleGroup: ShortcutBinding(
        action: ShortcutAction.openSingleGroup,
        label: 'Single Group',
        category: 'Accounts',
        key: LogicalKeyboardKey.keyS,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openMultipleGroups: ShortcutBinding(
        action: ShortcutAction.openMultipleGroups,
        label: 'Multiple Groups',
        category: 'Accounts',
        key: LogicalKeyboardKey.keyM,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openSingleLedger: ShortcutBinding(
        action: ShortcutAction.openSingleLedger,
        label: 'Single Ledger',
        category: 'Accounts',
        key: LogicalKeyboardKey.keyI,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openMultipleLedgers: ShortcutBinding(
        action: ShortcutAction.openMultipleLedgers,
        label: 'Multiple Ledgers',
        category: 'Accounts',
        key: LogicalKeyboardKey.keyU,
        modifier: ShortcutModifier.alt,
      ),

      // Vouchers
      ShortcutAction.openVoucherTypes: ShortcutBinding(
        action: ShortcutAction.openVoucherTypes,
        label: 'Voucher Types',
        category: 'Vouchers',
        key: LogicalKeyboardKey.keyO,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openCreateVoucher: ShortcutBinding(
        action: ShortcutAction.openCreateVoucher,
        label: 'Create Voucher',
        category: 'Vouchers',
        key: LogicalKeyboardKey.keyC,
        modifier: ShortcutModifier.alt,
      ),
      ShortcutAction.openDisplayVoucher: ShortcutBinding(
        action: ShortcutAction.openDisplayVoucher,
        label: 'Display Vouchers',
        category: 'Vouchers',
        key: LogicalKeyboardKey.keyD,
        modifier: ShortcutModifier.alt,
      ),

      // Quick Create (F-keys like Tally)
      ShortcutAction.openPaymentVoucher: ShortcutBinding(
        action: ShortcutAction.openPaymentVoucher,
        label: 'Payment Voucher',
        category: 'Quick Create',
        key: LogicalKeyboardKey.f5,
        modifier: ShortcutModifier.none,
      ),
      ShortcutAction.openReceiptVoucher: ShortcutBinding(
        action: ShortcutAction.openReceiptVoucher,
        label: 'Receipt Voucher',
        category: 'Quick Create',
        key: LogicalKeyboardKey.f6,
        modifier: ShortcutModifier.none,
      ),
      ShortcutAction.openSalesVoucher: ShortcutBinding(
        action: ShortcutAction.openSalesVoucher,
        label: 'Sales Voucher',
        category: 'Quick Create',
        key: LogicalKeyboardKey.f7,
        modifier: ShortcutModifier.none,
      ),
      ShortcutAction.openPurchaseVoucher: ShortcutBinding(
        action: ShortcutAction.openPurchaseVoucher,
        label: 'Purchase Voucher',
        category: 'Quick Create',
        key: LogicalKeyboardKey.f8,
        modifier: ShortcutModifier.none,
      ),
      ShortcutAction.openCreditNote: ShortcutBinding(
        action: ShortcutAction.openCreditNote,
        label: 'Credit Note',
        category: 'Quick Create',
        key: LogicalKeyboardKey.f8,
        modifier: ShortcutModifier.ctrl,
      ),
      ShortcutAction.openDebitNote: ShortcutBinding(
        action: ShortcutAction.openDebitNote,
        label: 'Debit Note',
        category: 'Quick Create',
        key: LogicalKeyboardKey.f9,
        modifier: ShortcutModifier.ctrl,
      ),

      // In-Screen Form Actions
      ShortcutAction.save: ShortcutBinding(
        action: ShortcutAction.save,
        label: 'Save',
        category: 'Actions',
        key: LogicalKeyboardKey.keyS,
        modifier: ShortcutModifier.ctrl,
      ),
      ShortcutAction.delete: ShortcutBinding(
        action: ShortcutAction.delete,
        label: 'Delete',
        category: 'Actions',
        key: LogicalKeyboardKey.keyD,
        modifier: ShortcutModifier.ctrl,
      ),
      ShortcutAction.update: ShortcutBinding(
        action: ShortcutAction.update,
        label: 'Update',
        category: 'Actions',
        key: LogicalKeyboardKey.keyU,
        modifier: ShortcutModifier.ctrl,
      ),
      ShortcutAction.edit: ShortcutBinding(
        action: ShortcutAction.edit,
        label: 'Edit',
        category: 'Actions',
        key: LogicalKeyboardKey.keyE,
        modifier: ShortcutModifier.ctrl,
      ),
      ShortcutAction.attach: ShortcutBinding(
        action: ShortcutAction.attach,
        label: 'Attach File',
        category: 'Actions',
        key: LogicalKeyboardKey.keyA,
        modifier: ShortcutModifier.ctrl,
      ),
      ShortcutAction.upload: ShortcutBinding(
        action: ShortcutAction.upload,
        label: 'Upload',
        category: 'Actions',
        key: LogicalKeyboardKey.keyO,
        modifier: ShortcutModifier.ctrl,
      ),

      // System
      ShortcutAction.openShortcuts: ShortcutBinding(
        action: ShortcutAction.openShortcuts,
        label: 'Keyboard Shortcuts',
        category: 'System',
        key: LogicalKeyboardKey.f1,
        modifier: ShortcutModifier.none,
      ),
      ShortcutAction.goBack: ShortcutBinding(
        action: ShortcutAction.goBack,
        label: 'Go Back',
        category: 'System',
        key: LogicalKeyboardKey.escape,
        modifier: ShortcutModifier.none,
      ),
    };
  }
}
