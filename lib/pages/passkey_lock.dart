import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:jumping_dot/jumping_dot.dart';

class PasskeyLock extends StatefulWidget {
  final VoidCallback onUnlock;

  const PasskeyLock({super.key, required this.onUnlock});

  @override
  State<PasskeyLock> createState() => _PasskeyLockState();
}

class _PasskeyLockState extends State<PasskeyLock> {
  final TextEditingController _passkeyController = TextEditingController();
  final FocusNode _passkeyFocusNode = FocusNode();
  String _errorMessage = '';
  bool _isLoading = false;
  final bool _showPasskey = false;
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isBiometricAvailable = false;

  @override
  void initState() {
    super.initState();
    // Only check availability here. Do NOT auto-open the biometric dialog.
    // The lock screen/dialog should be presented by the caller after login.
    _checkBiometricAvailability();
    // Auto-submit when the user has typed enough characters.
    _passkeyController.addListener(() {
      _onPasskeyChanged();
    });
    // Auto-attempt biometric if enabled
    _autoAttemptBiometric();
  }

  Future<void> _autoAttemptBiometric() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      bool biometricEnabled = prefs.getBool('biometricEnabled') ?? false;
      
      if (biometricEnabled && _isBiometricAvailable) {
        // Add a small delay to ensure UI is fully rendered
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          await _attemptBiometricUnlock();
        }
      }
    } catch (e) {
      // Silently fail - user can manually tap the button
    }
  }

  Future<void> _checkBiometricAvailability() async {
    try {
      _isBiometricAvailable = await _localAuth.canCheckBiometrics;
      setState(() {});
    } catch (e) {
      _isBiometricAvailable = false;
    }
  }

  Future<void> _attemptBiometricUnlock() async {
    if (!_isBiometricAvailable) {
      setState(() {
        _errorMessage = 'Biometric not available on this device';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Authenticate to unlock e-Akshar',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (didAuthenticate) {
        // Save biometric preference
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setBool('biometricEnabled', true);
        
        if (mounted) {
          widget.onUnlock();
        }
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Biometric authentication cancelled';
        });
      }
    } catch (e) {
      // Biometric failed, user can enter passkey instead
      setState(() {
        _isLoading = false;
        _errorMessage = 'Biometric Authentication failed';
      });
    }
  }

  Future<void> _verifyPasskey() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? savedPasskey = prefs.getString('appPasskey');

      // If no passkey is set, set it on first unlock
      if (savedPasskey == null || savedPasskey.isEmpty) {
        if (_passkeyController.text.length < 4) {
          setState(() {
            _errorMessage = 'Passkey must be at least 4 characters';
            _isLoading = false;
          });
          return;
        }
        await prefs.setString('appPasskey', _passkeyController.text);
        widget.onUnlock();
      } else if (_passkeyController.text == savedPasskey) {
        // Correct passkey
        widget.onUnlock();
      } else {
        // Wrong passkey
        setState(() {
          _errorMessage = 'Incorrect passkey. Try again';
          _passkeyController.clear();
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred. Try again';
        _isLoading = false;
      });
    }
  }

  // Called on every passkey text change. If the typed length meets the
  // required minimum (existing saved passkey length or 4), attempt verify.
  Future<void> _onPasskeyChanged() async {
    if (_isLoading) return;

    final String text = _passkeyController.text;
    if (text.isEmpty) return;

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? savedPasskey = prefs.getString('appPasskey');

      final int requiredLen = (savedPasskey != null && savedPasskey.isNotEmpty)
          ? savedPasskey.length
          : 4;

      if (text.length >= requiredLen) {
        // Attempt verification. _verifyPasskey handles loading state.
        await _verifyPasskey();
      }
    } catch (e) {
      // Ignore transient errors here; user can still press Log In.
    }
  }

  @override
  void dispose() {
    _passkeyController.removeListener(() {
      _onPasskeyChanged();
    });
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
            borderRadius: BorderRadius.circular(30),),
            width: 500,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // App Logo/Title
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

                // Passkey Input Field
                TextField(
                  controller: _passkeyController,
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
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color.fromARGB(0, 0, 0, 0),
                        width: 1,
                      ),
                    ),
                   
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color.fromARGB(218, 58, 58, 58),
                        width: 1,
                      ),
                    ),
                  ),
                  onSubmitted: (_) {
                    if (!_isLoading) {
                      _verifyPasskey();
                    }
                  },
                ),

                // Error Message
                if (_errorMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      '$_errorMessage!',
                      style: const TextStyle(
                        color: Color.fromARGB(255, 46, 46, 46),
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                const SizedBox(height: 20),

                // Unlock Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _verifyPasskey,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:   Color.fromARGB(255, 30, 45, 95),
                      disabledBackgroundColor: const Color.fromARGB(20, 0, 0, 0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ?  SizedBox(
                            height: 24,
                            width: 24,
                            child:  JumpingDots(
                              color: Colors.grey,
                              numberOfDots: 4,
                              innerPadding: 4,
                            ))
                        
                        : const Text(
                            'Unlock',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color.fromARGB(255, 206, 206, 206),
                            ),
                          ),
                  ),
                ),

                // Biometric Unlock Button
                if (_isBiometricAvailable)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _attemptBiometricUnlock,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: Color.fromARGB(255, 30, 45, 95),
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.fingerprint,
                          color: Color.fromARGB(255, 30, 45, 95),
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
