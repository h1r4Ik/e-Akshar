import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountProvider extends ChangeNotifier {
  static const String _defaultAccountId = 'akshar_depo';

  String _activeAccountId = _defaultAccountId;
  List<Map<String, dynamic>> _accounts = [];
  bool _isLoading = false;
  String _selectedBusinessYear = 'All';

  String get activeAccountId => _activeAccountId;
  List<Map<String, dynamic>> get accounts => _accounts;
  bool get isLoading => _isLoading;
  Map<String, dynamic>? get activeAccountData => getAccountById(_activeAccountId);
  String get selectedBusinessYear => _selectedBusinessYear;

  List<String> get availableBusinessYears {
    final currentYear = DateTime.now().year;
    final List<String> years = ['All'];
    // Generate years from current year + 1 down to 2025
    for (int y = currentYear ; y >= 2025; y--) {
      final nextYearShort = (y + 1) % 100;
      final nextYearShortStr = nextYearShort.toString().padLeft(2, '0');
      years.add('$y-$nextYearShortStr');
    }
    return years;
  }

  AccountProvider() {
    _loadActiveAccount();
    _loadSelectedBusinessYear();
    _loadAccounts();
  }

  Future<void> _loadActiveAccount() async {
    final prefs = await SharedPreferences.getInstance();
    _activeAccountId = prefs.getString('activeAccountId') ?? _defaultAccountId;
    if (kDebugMode) {
      debugPrint('[AccountProvider] Loaded activeAccountId=$_activeAccountId');
    }
    notifyListeners();
  }

  Future<void> _loadSelectedBusinessYear() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedBusinessYear = prefs.getString('selectedBusinessYear') ?? 'All';
    if (kDebugMode) {
      debugPrint('[AccountProvider] Loaded selectedBusinessYear=$_selectedBusinessYear');
    }
    notifyListeners();
  }

  Future<void> setSelectedBusinessYear(String year) async {
    if (year == _selectedBusinessYear) return;
    _selectedBusinessYear = year;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedBusinessYear', year);
    if (kDebugMode) {
      debugPrint('[AccountProvider] Saved selectedBusinessYear=$_selectedBusinessYear');
    }
    notifyListeners();
  }

  Future<void> _loadAccounts() async {
    _isLoading = true;
    notifyListeners();

    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('accounts').get();
      if (kDebugMode) {
        debugPrint(
          '[AccountProvider] Firestore returned ${snapshot.docs.length} account docs',
        );
      }
      _accounts = snapshot.docs
          .map(
            (doc) => {
              'id': doc.id,
              ...doc.data(),
            },
          )
          .toList();

      if (kDebugMode) {
        final accountIds = _accounts.map((account) => account['id']).toList();
        debugPrint('[AccountProvider] Account ids: $accountIds');
      }
    } catch (_) {
      if (kDebugMode) {
        debugPrint('[AccountProvider] Failed to load accounts');
      }
      _accounts = [];
    } finally {
      _isLoading = false;
      if (kDebugMode) {
        debugPrint(
          '[AccountProvider] Finished loading accounts. isLoading=$_isLoading, count=${_accounts.length}',
        );
      }
      await _saveActiveAccountNameToPrefs();
      notifyListeners();
    }
  }

  Future<void> refreshAccounts() async {
    if (kDebugMode) {
      debugPrint('[AccountProvider] refreshAccounts() called');
    }
    await _loadAccounts();
  }

  Future<void> setActiveAccount(String accountId) async {
    if (accountId.isEmpty || accountId == _activeAccountId) return;

    if (kDebugMode) {
      debugPrint(
        '[AccountProvider] Switching account from $_activeAccountId to $accountId',
      );
    }
    _activeAccountId = accountId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('activeAccountId', accountId);
    await _saveActiveAccountNameToPrefs();
    notifyListeners();
  }

  Future<void> _saveActiveAccountNameToPrefs() async {
    try {
      final activeAccount = getAccountById(_activeAccountId);
      final activeName = activeAccount?['name']?.toString() ??
          activeAccount?['displayName']?.toString() ??
          activeAccount?['id']?.toString() ??
          '';
      if (activeName.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('activeAccountName', activeName);
        if (kDebugMode) {
          debugPrint('[AccountProvider] Saved activeAccountName=$activeName to SharedPreferences');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AccountProvider] Failed to save active account name: $e');
      }
    }
  }

  Map<String, dynamic>? getAccountById(String accountId) {
    for (final account in _accounts) {
      if (account['id']?.toString() == accountId) {
        return account;
      }
    }
    return null;
  }
}
