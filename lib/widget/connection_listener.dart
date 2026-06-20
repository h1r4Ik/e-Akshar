import 'dart:async';

import 'package:e_akshar/services/connectivity_service.dart';
import 'package:flutter/material.dart';

class ConnectionListener extends StatefulWidget {
  final Widget child;

  const ConnectionListener({super.key, required this.child});

  @override
  State<ConnectionListener> createState() => _ConnectionListenerState();
}

class _ConnectionListenerState extends State<ConnectionListener> {
  StreamSubscription<bool>? _sub;
  bool? _isOnline;
  bool _showBanner = false;
  bool _isOfflineBanner = false;
  bool _offlineDismissed = false;
  bool _hasInitialState = false;
  bool isMobile = MediaQueryData.fromView(WidgetsBinding.instance.window).size.width < 600;

  @override
  void initState() {
    super.initState();
    _sub = ConnectivityService.instance.connectionStream.listen(_handleChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _handleChange(ConnectivityService.instance.currentStatus);
    });
  }

  void _handleChange(bool online) {
    final previous = _isOnline;
    _isOnline = online;

    if (!mounted) return;

    if (!_hasInitialState) {
      _hasInitialState = true;
      return;
    }

    if (online == false && previous != false) {
      setState(() {
        _showBanner = true;
        _isOfflineBanner = true;
        _offlineDismissed = false;
      });
    } else if (online == true && previous == false) {
      setState(() {
        _showBanner = true;
        _isOfflineBanner = false;
        _offlineDismissed = false;
      });

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && !_isOfflineBanner) {
          setState(() {
            _showBanner = false;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_showBanner)
        isMobile?
            Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Material(
              color: _isOfflineBanner
                  ? _offlineDismissed?const Color.fromARGB(181, 60, 13, 13):const Color(0xFFE94B4B)
                  : const Color(0xFF2DBE60),
              child: SizedBox(
                height:_offlineDismissed?MediaQuery.of(context).padding.top: MediaQuery.of(context).padding.top + 60,
                child: Padding(
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).padding.top + 16,
                    left: 20,
                    right: 20,
                    bottom: 16,
                  ),
                  child: Opacity(
                    opacity: _offlineDismissed && _isOfflineBanner ? 0 : 1,
                    child: IgnorePointer(
                      ignoring: _offlineDismissed && _isOfflineBanner,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isOfflineBanner)
                            const Icon(
                              Icons.signal_cellular_nodata,
                              color: Colors.white,
                              size: 20,
                            ),
                          if (_isOfflineBanner) const SizedBox(width: 10),
                          Text(
                            _isOfflineBanner
                                ? 'No internet connection'
                                : 'Back online',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (_isOfflineBanner) const SizedBox(width: 20),
                          if (_isOfflineBanner)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                setState(() {
                                  _offlineDismissed = true;
                                });
                              },
                              child: Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
     
     :    Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Material(
              color: _isOfflineBanner
                  ? const Color(0xFFE94B4B)
                  : const Color(0xFF2DBE60),
              child: SizedBox(
                height:_offlineDismissed?MediaQuery.of(context).padding.bottom+10: MediaQuery.of(context).padding.bottom + 40,
                child: Padding(
                  padding: EdgeInsets.only(
                    top:5,
                    left: 20,
                    right: 20,
                    bottom: MediaQuery.of(context).padding.bottom ,
                  ),
                  child: Opacity(
                    opacity: _offlineDismissed && _isOfflineBanner ? 0 : 1,
                    child: IgnorePointer(
                      ignoring: _offlineDismissed && _isOfflineBanner,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isOfflineBanner)
                            const Icon(
                              Icons.signal_cellular_nodata,
                              color: Colors.white,
                              size: 22,
                            ),
                          if (_isOfflineBanner) const SizedBox(width: 20),
                          Text(
                            _isOfflineBanner
                                ? 'No internet connection'
                                : 'Back online',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (_isOfflineBanner) const SizedBox(width: 20),
                          if (_isOfflineBanner)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                setState(() {
                                  _offlineDismissed = true;
                                });
                              },
                              child: Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
     
      ],
    );
  }
}
