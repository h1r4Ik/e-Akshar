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

  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _pollTimer;
  bool _lastStatus = true;
  bool _isChecking = false; // <-- 1. Guard flag
  int _consecutiveFailures = 0;
  int _consecutiveSuccesses = 0;
  bool _isAppResumed = true;

  bool get currentStatus => _lastStatus;

  void _init() {
    // Listen to platform connectivity changes as a heuristic
    _sub = Connectivity().onConnectivityChanged.listen((_) {
      _runCheck(source: 'platform change');
    });

    // <-- 2. Increased poll interval from 1s to 5s
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _runCheck(
        timeout: const Duration(seconds: 2),
        source: 'poll',
      );
    });

    // Initial one-time check
    () async {
      _isChecking = true;
      try {
        final online = await _checkInternet();
        _lastStatus = online;
        if (kDebugMode) {
          debugPrint('[ConnectivityService] initial => online=$online');
        }
        _controller.add(online);
      } finally {
        _isChecking = false;
      }
    }();
  }

  // <-- 3. Guarded check prevents overlapping DNS lookups
  Future<void> _runCheck({
    Duration timeout = const Duration(seconds: 1),
    required String source,
  }) async {
    if (!_isAppResumed || _isChecking) return;

    _isChecking = true;
    try {
      final online = await _checkInternet(timeout: timeout);
      if (!_isAppResumed) return;
      if (kDebugMode) {
        debugPrint('[ConnectivityService] $source => online=$online');
      }
      _scheduleStatusUpdate(online);
    } finally {
      _isChecking = false;
    }
  }

  void _scheduleStatusUpdate(bool online) {
    if (online == _lastStatus) {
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
    _consecutiveFailures = 0;
    _consecutiveSuccesses = 0;
    if (online != _lastStatus) {
      _lastStatus = online;
      _controller.add(online);
    }
  }

  Future<bool> _checkInternet({
    Duration timeout = const Duration(seconds: 1),
  }) async {
    try {
      final result =
          await InternetAddress.lookup('example.com').timeout(timeout);
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _pollTimer?.cancel();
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
      _runCheck(source: 'resume check');
    } else {
      _consecutiveFailures = 0;
      _consecutiveSuccesses = 0;
    }
  }
}
