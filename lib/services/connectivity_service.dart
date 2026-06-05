import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Simple connectivity checker that emits `true` when internet is reachable
/// and `false` when not. Uses connectivity_plus stream + an active DNS
/// lookup to verify real internet access.
class ConnectivityService with WidgetsBindingObserver {
  ConnectivityService._internal() {
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  static final ConnectivityService instance = ConnectivityService._internal();

  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  Stream<bool> get connectionStream => _controller.stream;

  StreamSubscription<ConnectivityResult>? _sub;
  bool _lastStatus = true;
  bool? _pendingStatus;
  Timer? _pendingTimer;
  Timer? _pollTimer;
  int _consecutiveFailures = 0;
  int _consecutiveSuccesses = 0;
  bool _isAppResumed = true;

  bool get currentStatus => _lastStatus;

  void _init() {
    // Listen to platform connectivity changes as a heuristic
    _sub = Connectivity().onConnectivityChanged.listen((_) async {
      if (!_isAppResumed) return;
      final online = await _checkInternet();
      if (kDebugMode) {
        debugPrint('[ConnectivityService] platform change => online=$online');
      }
      _scheduleStatusUpdate(online);
    });

    // Periodically poll every second to reliably detect changes.
    _pollTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!_isAppResumed) return;
      final online = await _checkInternet(timeout: const Duration(seconds: 2));
      if (kDebugMode) {
        debugPrint('[ConnectivityService] poll => online=$online');
      }
      _scheduleStatusUpdate(online);
    });

    // initial one-time check
    () async {
      final online = await _checkInternet();
      _lastStatus = online;
      if (kDebugMode) {
        debugPrint('[ConnectivityService] initial => online=$online');
      }
      _controller.add(online);
    }();
  }

  void _scheduleStatusUpdate(bool online) {
    if (online == _lastStatus) {
      _pendingTimer?.cancel();
      _pendingTimer = null;
      _pendingStatus = null;
      _consecutiveFailures = 0;
      _consecutiveSuccesses = 0;
      return;
    }

    if (online) {
      _consecutiveSuccesses += 1;
      _consecutiveFailures = 0;
      if (_consecutiveSuccesses >= 3) {
        _commitStatus(true);
      }
    } else {
      _consecutiveFailures += 1;
      _consecutiveSuccesses = 0;
      if (_consecutiveFailures >= 3) {
        _commitStatus(false);
      }
    }
  }

  void _commitStatus(bool online) {
    _pendingTimer?.cancel();
    _pendingTimer = null;
    _pendingStatus = null;
    _consecutiveFailures = 0;
    _consecutiveSuccesses = 0;
    if (online != _lastStatus) {
      _lastStatus = online;
      _controller.add(online);
    }
  }

  Future<bool> _checkInternet({Duration timeout = const Duration(seconds: 1)}) async {
    try {
      final result = await InternetAddress.lookup('example.com').timeout(timeout);
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _pollTimer?.cancel();
    _pendingTimer?.cancel();
    _controller.close();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isAppResumed == resumed) return;

    _isAppResumed = resumed;
    if (kDebugMode) {
      debugPrint('[ConnectivityService] lifecycle => $state');
    }

    if (resumed) {
      _performImmediateCheck();
    } else {
      _pendingTimer?.cancel();
      _pendingTimer = null;
      _pendingStatus = null;
      _consecutiveFailures = 0;
      _consecutiveSuccesses = 0;
    }
  }

  Future<void> _performImmediateCheck() async {
    final online = await _checkInternet();
    if (kDebugMode) {
      debugPrint('[ConnectivityService] resume check => online=$online');
    }
    _scheduleStatusUpdate(online);
  }
}
