import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';

class PasskeyLock extends StatefulWidget {
  final VoidCallback onUnlock;

  const PasskeyLock({super.key, required this.onUnlock});

  @override
  State<PasskeyLock> createState() => _PasskeyLockState();
}

class _PasskeyLockState extends State<PasskeyLock> {
  final TextEditingController _passkeyController = TextEditingController();
  String _errorMessage = '';
  bool _isLoading = false;
  bool _showPasskey = false;
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isBiometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
    _attemptBiometricUnlock();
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
    if (!_isBiometricAvailable) return;

    try {
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Authenticate to unlock e-Akshar',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (didAuthenticate) {
        widget.onUnlock();
      }
    } catch (e) {
      // Biometric failed, user can enter passkey instead
      setState(() {
        _errorMessage = 'Biometric authentication failed. Use passkey instead.';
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
          _errorMessage = 'Incorrect passkey. Try again.';
          _passkeyController.clear();
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred. Try again.';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _passkeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E3A5F),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(54.0),
          child: Container(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // App Logo/Title
                const Icon(
                  Icons.lock_outline,
                size: 80,
                color: Color(0xFF8DC6FB),
              ),
              const SizedBox(height: 24),
              const Text(
                'e-Akshar',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Enter your passkey to unlock',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFFB0C4DE),
                ),
              ),
              const SizedBox(height: 40),

              // Passkey Input Field
              TextField(
                controller: _passkeyController,
                obscureText: !_showPasskey,
                enabled: !_isLoading,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  letterSpacing: 2,
                ),
                decoration: InputDecoration(
                  hintText: '••••••••',
                  hintStyle: const TextStyle(color: Color(0xFF708090)),
                  filled: true,
                  fillColor: const Color(0xFF0F172A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF8DC6FB)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF8DC6FB),
                      width: 2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF8DC6FB),
                      width: 2,
                    ),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showPasskey
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xFF8DC6FB),
                    ),
                    onPressed: () {
                      setState(() {
                        _showPasskey = !_showPasskey;
                      });
                    },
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
                    _errorMessage,
                    style: const TextStyle(
                      color: Color(0xFFFF6B6B),
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              const SizedBox(height: 32),

              // Unlock Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _verifyPasskey,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8DC6FB),
                    disabledBackgroundColor: const Color(0xFF708090),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Color(0xFF1E3A5F),
                            ),
                          ),
                        )
                      : const Text(
                          'Unlock',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E3A5F),
                          ),
                        ),
                ),
              ),

              // Biometric Option
              if (_isBiometricAvailable)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: TextButton(
                    onPressed: _attemptBiometricUnlock,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.fingerprint,
                          color: Color(0xFF8DC6FB),
                          size: 24,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Use Biometric',
                          style: TextStyle(
                            color: Color(0xFF8DC6FB),
                            fontSize: 16,
                          ),
                        ),
                      ],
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
