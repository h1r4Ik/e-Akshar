import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:e_akshar/services/biometric_helper.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

class PasskeyLock extends StatefulWidget {
  final VoidCallback onUnlock;
  const PasskeyLock({super.key, required this.onUnlock});

  @override
  State<PasskeyLock> createState() => _PasskeyLockState();
}

class _PasskeyLockState extends State<PasskeyLock> {
  final TextEditingController _passkeyController = TextEditingController();
  final FocusNode _passkeyFocusNode = FocusNode();
  final LocalAuthentication _localAuth = LocalAuthentication();
  final BiometricHelper _biometricHelper = BiometricHelper();
  List<BiometricType> _availableBiometrics = [];
  bool _isBiometricAvailable = false;
  String _errorMessage = '';
  bool _isLoading = false;
  bool biometricAuthSucceeded = false;
  Timer? _focusTimer;
  Timer? _errorTimer;
  bool _isDisposed = false;
  int _passkeyLength = 4;

  @override
  void initState() {
    super.initState();
    _passkeyController.addListener(_onPasskeyChanged);
    _initPasskeyLength();

    _checkBiometricAvailability().then((_) {
      if (mounted) {
        _autoAttemptBiometric();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _focusPasskeyField());
  }

  Future<void> _initPasskeyLength() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPasskey = prefs.getString('appPasskey') ?? '';
    if (mounted && savedPasskey.isNotEmpty) {
      setState(() {
        _passkeyLength = savedPasskey.length;
      });
    }
  }

 void _focusPasskeyField() {
  if (!mounted || _isDisposed) return;

  _focusTimer?.cancel();
  _focusTimer = Timer(const Duration(milliseconds: 50), () {
    if (!mounted || _isDisposed) return;

    FocusScope.of(context).requestFocus(_passkeyFocusNode);
    _passkeyFocusNode.requestFocus();

    if (_passkeyController.text.isNotEmpty) {
      _passkeyController.selection = TextSelection.fromPosition(
        TextPosition(offset: _passkeyController.text.length),
      );
    }

    if (_isMobile) {
      SystemChannels.textInput.invokeMethod('TextInput.show');
    }
  });
}
  void _openKeyboard() {
    _focusPasskeyField();
  }

  bool get _isMobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  Future<void> _verifyPasskey() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPasskey = prefs.getString('appPasskey');
      final input = _passkeyController.text.trim();

      if (input.length < 4) {
        setState(() {
          _errorMessage = 'Passkey must be at least 4 characters';
          _isLoading = false;
        });
        return;
      }

      if (savedPasskey == null || savedPasskey.isEmpty) {
        await prefs.setString('appPasskey', input);
        if (mounted) widget.onUnlock();
        return;
      }

      if (input == savedPasskey) {
        if (mounted) widget.onUnlock();
      } else {
        setState(() {
          _errorMessage = 'Incorrect passkey';
          _passkeyController.clear();
          _isLoading = false;
        });

        // Keep focus so user can retry immediately
        _focusTimer?.cancel();
        _focusTimer = Timer(const Duration(milliseconds: 100), () {
          if (mounted) {
            _focusPasskeyField();
          }
        });

        // Remove error after 2 seconds
        _errorTimer?.cancel();
        _errorTimer = Timer(const Duration(seconds: 2), () {
          if (mounted && _errorMessage == 'Incorrect passkey') {
            setState(() {
              _errorMessage = '';
            });
          }
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error occurred. Try again';
        _isLoading = false;
      });
    }
  }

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
      final canCheck = await _biometricHelper.isBiometricAvailable();
      if (!canCheck) {
        _isBiometricAvailable = false;
        return;
      }

      _availableBiometrics = await _biometricHelper.getAvailableBiometrics();
      _isBiometricAvailable = _availableBiometrics.isNotEmpty;
      setState(() {});
      debugPrint('Available biometrics: $_availableBiometrics');
    } catch (e) {
      debugPrint('Biometric check failed: $e');
      _isBiometricAvailable = false;
    }
  }

  Widget _buildDotInput() {
    final text = _passkeyController.text;

    final int length = _passkeyLength;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        length,
        (index) {
          final isFilled = index < text.length;
          final isCurrent = index == text.length;

          Color dotColor;
          if (isCurrent) {
            dotColor = Theme.of(context).secondaryHeaderColor.withAlpha(150);
          } else if (isFilled) {
            dotColor = Theme.of(context).primaryColor;
          } else {
            dotColor = Theme.of(context).secondaryHeaderColor.withAlpha(150);
          }

          return Padding(
            padding: const EdgeInsets.only(right: 10.0),
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
                border: Border.all(
                  color: dotColor.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
            ),
          );
        },
      ),
    );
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
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Unlock e-Akshar',
        authMessages: const <AuthMessages>[
          AndroidAuthMessages(
            signInTitle: 'Unlock e-Akshar',
            cancelButton: 'Use Passkey',
          ),
          IOSAuthMessages(
            cancelButton: 'Use Passkey',
          ),
        ],
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
          useErrorDialogs: true,
        ),
      );

      if (didAuthenticate && mounted) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('biometricEnabled', true);
          setState(() {
            biometricAuthSucceeded = true;
          });
          await Future.delayed(const Duration(milliseconds: 500));
        widget.onUnlock();
        return;
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _focusPasskeyField();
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
          errorMsg = '';
      }

      if (mounted) {
        setState(() {
          _errorMessage = errorMsg;
          _isLoading = false;
          
        });
        _focusPasskeyField();
      }
    } catch (e) {
      debugPrint('Biometric error: $e');
      if (mounted) {
        setState(() {
          _errorMessage = '';

          _isLoading = false;
        });
        _focusPasskeyField(); // ✅ Focus passkey
      }
    }
  }

  Future<void> _onPasskeyChanged() async {
    if (_isLoading) return;

    final text = _passkeyController.text;
    debugPrint('Passkey changed: $text');

    if (_errorMessage.isNotEmpty) {
      setState(() {
        _errorMessage = '';
      });
    }

    if (text.isEmpty) {
      setState(() {});
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPasskey = prefs.getString('appPasskey') ?? '';

      final requiredLen = savedPasskey.isEmpty ? 4 : savedPasskey.length;

      if (text.length >= requiredLen) {
        await _verifyPasskey();
      }
    } catch (e) {
      debugPrint('Error in _onPasskeyChanged: $e');
    }

    setState(() {
      // Trigger UI update when passkey changes
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _focusTimer?.cancel();
    _errorTimer?.cancel();
    _passkeyController.removeListener(_onPasskeyChanged);
    _passkeyController.dispose();
    _passkeyFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openKeyboard,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                // boxShadow: [
                //   BoxShadow(
                //     color: const Color.fromARGB(106, 0, 0, 0),
                //     blurRadius: 10,
                //     offset: const Offset(0, 4),
                //   ),
                // ],
                borderRadius: BorderRadius.circular(30),
              ),
              width: 500,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/logo_tr.png', width: 250),
                  const SizedBox(height: 30),
                  Text(
                    'Enter your passkey to unlock!',
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.color
                          ?.withAlpha(180),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 1,
                    height: 1,
                    child: TextField(
                      controller: _passkeyController,
                      focusNode: _passkeyFocusNode,
                      autofocus: true,
                      cursorColor: Colors.transparent,
                      keyboardType: TextInputType.visiblePassword,
                      textInputAction: TextInputAction.done,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isCollapsed: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onSubmitted: (_) => _verifyPasskey(),
                    ),
                  ),
                  GestureDetector(
                    onTap: _openKeyboard,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      child: _buildDotInput(),
                    ),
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
                  if (_isBiometricAvailable && _availableBiometrics.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: OutlinedButton.icon(
                          onPressed:
                              _isLoading ? null : _attemptBiometricUnlock,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Theme.of(context).cardColor,
                            side: BorderSide(
                                color: Theme.of(context)
                                        .secondaryHeaderColor
                                        .withAlpha(180) ??
                                    Colors.grey,
                                width: 0.5),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: Icon(
                            Icons.fingerprint,
                            color: biometricAuthSucceeded ? Colors.green :
                            Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.color
                                ?.withAlpha(180),
                            size: 24,
                          ),
                          label: Text(
                            'Unlock with Biometric',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.color
                                  ?.withAlpha(180),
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
      ),
    );
  }
}
