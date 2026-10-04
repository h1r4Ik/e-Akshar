import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:e_akshar/services/shortcut_service.dart';

/// ChangeNotifier provider that wraps ShortcutService for reactive UI
class ShortcutProvider extends ChangeNotifier {
  final ShortcutService _service = ShortcutService();

  /// Whether the service is ready
  bool get isReady => _service.isInitialized;

  /// Get all bindings
  Map<ShortcutAction, ShortcutBinding> get bindings => _service.bindings;

  /// Get bindings grouped by category
  Map<String, List<ShortcutBinding>> get bindingsByCategory =>
      _service.bindingsByCategory;

  /// Category display order
  List<String> get categoryOrder => ShortcutService.categoryOrder;

  /// Initialize the service
  Future<void> init() async {
    await _service.init();
    notifyListeners();
  }

  /// Get the binding for a specific action
  ShortcutBinding? getBindingForAction(ShortcutAction action) =>
      _service.bindings[action];

  /// Find binding for a key event
  ShortcutBinding? findBinding(
          LogicalKeyboardKey key, ShortcutModifier modifier) =>
      _service.findBinding(key, modifier);

  /// Get conflict for a proposed key combination
  ShortcutBinding? getConflict(
    LogicalKeyboardKey key,
    ShortcutModifier modifier, {
    ShortcutAction? excludeAction,
  }) =>
      _service.getConflict(key, modifier, excludeAction: excludeAction);

  /// Update a shortcut binding. Returns error message if conflict, null on success.
  Future<String?> updateBinding(
    ShortcutAction action,
    LogicalKeyboardKey newKey,
    ShortcutModifier newModifier,
  ) async {
    final error = await _service.updateBinding(action, newKey, newModifier);
    if (error == null) {
      notifyListeners();
    }
    return error;
  }

  /// Reset all bindings to factory defaults
  Future<void> resetToDefaults() async {
    await _service.resetToDefaults();
    notifyListeners();
  }

  /// Get the shortcut letter for a given action (for sidebar highlight)
  /// Returns null if the shortcut uses a modifier other than Alt, or is an F-key
  String? getShortcutLetter(ShortcutAction action) {
    final binding = _service.bindings[action];
    if (binding == null) return null;
    // Only return the letter if it's a single character key
    final label = binding.key.keyLabel;
    if (label.length == 1) return label.toUpperCase();
    return null;
  }

  /// Determine the modifier from a raw key event
  static ShortcutModifier getModifierFromEvent(KeyEvent event) {
    final isCtrl = HardwareKeyboard.instance.isControlPressed;
    final isAlt = HardwareKeyboard.instance.isAltPressed;

    if (isCtrl && isAlt) return ShortcutModifier.ctrlAlt;
    if (isCtrl) return ShortcutModifier.ctrl;
    if (isAlt) return ShortcutModifier.alt;
    return ShortcutModifier.none;
  }
}
