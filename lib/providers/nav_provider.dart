import 'package:flutter/material.dart';

class NavProvider extends ChangeNotifier {
  int _currentIndex = 7;
  final Set<int> _expandedDropdowns = {};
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


  void openVoucherEditor({
    required String voucherType,
    required String voucherId,
    required Map<String, dynamic> voucherData,
  }) {
    _currentIndex = 16;
    _params = {
      'voucherType': voucherType,
      'voucherId': voucherId,
      'voucherData': voucherData,
      'isEdit': true,
    };
    notifyListeners();
  }

  void closeAllDropdowns() {
    _expandedDropdowns.clear();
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
        _expandedDropdowns.clear();
      } else {
        _expandedDropdowns.removeWhere((index) => index != 0 && index != 4);
      }
      _expandedDropdowns.add(dropdownIndex);
    }
    notifyListeners();
  } String? _selectedAccountId;
  String? get selectedAccountId => _selectedAccountId;

  AccountNavMode _accountNavMode = AccountNavMode.manage;
  AccountNavMode get accountNavMode => _accountNavMode;



  void openManageAccounts() {
    _accountNavMode = AccountNavMode.manage;
    _selectedAccountId = null;
    _currentIndex = 30;
    notifyListeners();
  }

  void openCreateAccount() {
    _accountNavMode = AccountNavMode.create;
    _selectedAccountId = null;
    _currentIndex = 31;
    notifyListeners();
  }

  void openViewAccount(String accountId) {
    _accountNavMode = AccountNavMode.view;
    _selectedAccountId = accountId;
    _currentIndex = 32;
    notifyListeners();
  }

  void openEditAccount(String accountId) {
    _accountNavMode = AccountNavMode.edit;
    _selectedAccountId = accountId;
    _currentIndex = 33;
    notifyListeners();
  }



}



enum AccountNavMode {
  manage,
  create,
  view,
  edit,
}