import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';

class PasskeyLock extends StatefulWidget {
  final VoidCallback onUnlock;
  const PasskeyLock({super.key, required this.onUnlock});

  @override
  State<PasskeyLock> createState() => _PasskeyLockState();
}

class _PasskeyLockState extends State<PasskeyLock> {
  final TextEditingController _passkeyController = TextEditingController();
  final FocusNode _passkeyFocusNode = FocusNode();
    final bool _hasUserInteracted = false; 
  String _errorMessage = '';
  bool _isLoading = false;
  final bool _showPasskey = false;
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isBiometricAvailable = false;
  final List<BiometricType> _availableBiometrics = [];
  bool _autoAttempted = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
    _passkeyController.addListener(() => _onPasskeyChanged());
  }


void _focusPasskeyField() {
  if (mounted) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _passkeyFocusNode.requestFocus();
      _passkeyController.selection = TextSelection.fromPosition(
        TextPosition(offset: _passkeyController.text.length),
      );
    });
  }
}


bool get _isMobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> _autoAttemptBiometric() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final biometricEnabled = prefs.getBool('biometricEnabled') ?? false;
      
      if (biometricEnabled && _availableBiometrics.isNotEmpty) {
        if (mounted) await _attemptBiometricUnlock();
      }
    } catch (e) {
      debugPrint('Auto biometric failed: $e');
    }
  }

  Future<void> _checkBiometricAvailability() async {
      if (!_isMobile) {
    debugPrint('🖥️ Windows/Desktop - skipping biometrics');
    return;
  }
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!canCheck) {
        _isBiometricAvailable = false;
        // No biometrics available -> focus passkey
        _focusPasskeyField();
        return;
      }

      // Get available biometric types
      final available = await _localAuth.getAvailableBiometrics();
      _availableBiometrics.clear();
      _availableBiometrics.addAll(available);
      _isBiometricAvailable = _availableBiometrics.isNotEmpty;

      setState(() {});
      debugPrint('Available biometrics: $_availableBiometrics');
      // Attempt biometric automatically once after availability is known
      if (!_autoAttempted) {
        _autoAttempted = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _autoAttemptBiometric());
      }
    } catch (e) {
      debugPrint('Biometric check failed: $e');
      _isBiometricAvailable = false;
    }
  }

Future<void> _attemptBiometricUnlock() async {
 if (!_isMobile || _availableBiometrics.isEmpty) {
    debugPrint('🖥️ Not mobile or no biometrics - skipping auto');
    _focusPasskeyField();  
    return;
  }
  setState(() {
    _isLoading = true;
    _errorMessage = '';
  });

  try {
    // Race biometric auth with a timeout so the user can still fallback to passkey
    final authFuture = _localAuth.authenticate(
      localizedReason: 'Unlock e-Akshar (or use passkey)',
      options: const AuthenticationOptions(
        stickyAuth: true,
        biometricOnly: false,
        useErrorDialogs: true,
      ),
    );

    final result = await Future.any([authFuture, Future.delayed(const Duration(seconds: 10), () => null)]);

    if (result == null) {
      // timed out; allow passkey entry
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Biometric timed out. Use passkey to unlock.';
        });
        _focusPasskeyField();
      }
      return;
    }

    final bool didAuthenticate = result as bool;

    if (didAuthenticate && mounted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('biometricEnabled', true);
      widget.onUnlock();
      return;
    }
  } on PlatformException catch (e) {
    String errorMsg = '';
    switch (e.code) {
      case 'userCanceled':
      case 'authInterrupted':
        
        errorMsg = '';
        break;
      case 'notEnrolled':
        errorMsg = 'No biometrics enrolled';
        break;
      case 'lockedOut':
        errorMsg = 'Too many attempts. Try passkey';
        break;
      case 'passcodeNotSet':
        errorMsg = 'Set device passcode first';
        break;
      default:
        errorMsg = 'Biometrics unavailable';
    }
    
    if (mounted) {
      setState(() {
        _errorMessage = errorMsg;
        _isLoading = false;
      });
      if (errorMsg.isEmpty) {
        _focusPasskeyField();  
      }
    }
  } catch (e) {
    debugPrint('Biometric error: $e');
    if (mounted) {
      setState(() {
        _errorMessage = '';
        _isLoading = false;
      });
      _focusPasskeyField(); 
    }
  }
}

  Future<void> _verifyPasskey() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      String? savedPasskey = prefs.getString('appPasskey');

      if (savedPasskey == null || savedPasskey.isEmpty) {
        if (_passkeyController.text.length < 4) {
          setState(() {
            _errorMessage = 'Passkey must be at least 4 characters';
            _isLoading = false;
          });
          return;
        }
        await prefs.setString('appPasskey', _passkeyController.text);
        if (mounted) widget.onUnlock();
      } else if (_passkeyController.text == savedPasskey) {
        if (mounted) widget.onUnlock();
      } else {
        setState(() {
          _errorMessage = 'Incorrect passkey. Try again';
          _passkeyController.clear();
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error occurred. Try again';
        _isLoading = false;
      });
    }
  }

  Future<void> _onPasskeyChanged() async {
    if (_isLoading) return;

    final text = _passkeyController.text;
    if (text.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPasskey = prefs.getString('appPasskey') ?? '';
      final requiredLen = savedPasskey.isEmpty ? 4 : savedPasskey.length;

      if (text.length >= requiredLen) {
        await _verifyPasskey();
      }
    } catch (e) {
      // Ignore - user can press button
    }
  }

  @override
  void dispose() {
    _passkeyController.removeListener(_onPasskeyChanged);
    _passkeyController.dispose();
    _passkeyFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 233, 233, 233),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 255, 255, 255),
              boxShadow: [
                BoxShadow(
                  color: const Color.fromARGB(106, 0, 0, 0),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
              borderRadius: BorderRadius.circular(30),
            ),
            width: 500,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/logo_tr.png', width: 300),
                const SizedBox(height: 14),
                const Text(
                  'Enter your passkey to unlock!',
                  style: TextStyle(
                    fontSize: 16,
                    color: Color.fromARGB(255, 41, 41, 41),
                  ),
                ),
                const SizedBox(height: 20),

                TextField(
                  controller: _passkeyController,
                  focusNode: _passkeyFocusNode, 
                  obscureText: !_showPasskey,
                  enabled: !_isLoading,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color.fromARGB(255, 33, 33, 33),
                    fontSize: 25,
                    letterSpacing: 2,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color.fromARGB(38, 0, 0, 0),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color.fromARGB(0, 0, 0, 0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color.fromARGB(218, 58, 58, 58)),
                    ),
                  ),
                  onSubmitted: (_) => _isLoading ? null : _verifyPasskey(),
                ),

                if (_errorMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      _errorMessage,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _verifyPasskey,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 30, 45, 95),
                      disabledBackgroundColor: const Color.fromARGB(20, 0, 0, 0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLoading
                        ?  SizedBox(
                            height: 14,
                            width: 14,
                            child:  LoadingAnimationWidget.progressiveDots(
                              color: Colors.white,
                              size: 40,
                            ),
                          )
                            : const Text(
                            'Unlock',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color.fromARGB(255, 255, 255, 255),
                            ),
                          ),
                      
                  ),
                ),

                //  Only show if actually available + enrolled
                if (_availableBiometrics.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _attemptBiometricUnlock,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color.fromARGB(255, 30, 45, 95), width: 2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: Icon(
                          Icons.fingerprint,
                          color: const Color.fromARGB(255, 30, 45, 95),
                          size: 24,
                        ),
                        label: const Text(
                          'Unlock with Biometric',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color.fromARGB(255, 30, 45, 95),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
