import 'package:flutter/material.dart';

class NavProvider extends ChangeNotifier {
  int _currentIndex = 7; // Start with Billing (index 7)
  final Set<int> _expandedDropdowns = {}; // Track which dropdowns are expanded
  Map<String, dynamic>? _params;

  int get currentIndex => _currentIndex;

  Map<String, dynamic>? get params => _params;

  void setIndex(int index) {
    _currentIndex = index;
    _params = null;
    notifyListeners();
  }

  void setIndexWithParams(int index, Map<String, dynamic>? params) {
    _currentIndex = index;
    _params = params;
    notifyListeners();
  }

  //  Add this method to NavProvider
  void closeAllDropdowns() {
    _expandedDropdowns.clear(); // Clear all expanded dropdown states
    notifyListeners();
  }

  bool isDropdownExpanded(int dropdownIndex) {
    return _expandedDropdowns.contains(dropdownIndex);
  }

  void toggleDropdown(int dropdownIndex, {bool isMainDropdown = false}) {
    if (_expandedDropdowns.contains(dropdownIndex)) {
      _expandedDropdowns.remove(dropdownIndex);
    } else {
      if (isMainDropdown) {
        // For main dropdowns, collapse all other dropdowns
        _expandedDropdowns.clear();
      } else {
        // For nested dropdowns, only collapse other nested dropdowns within the same parent
        // Remove all nested dropdowns (indices 1, 2, etc.) but keep main dropdowns (index 0)
        _expandedDropdowns.removeWhere((index) => index != 0);
      }
      _expandedDropdowns.add(dropdownIndex);
    }
    notifyListeners();
  }
}
