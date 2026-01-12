// biometric_helper.dart
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricHelper {
  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> authenticate() async {
    try {
      final bool canCheck = await _auth.canCheckBiometrics;
      final bool supported = await _auth.isDeviceSupported();

      if (!canCheck && !supported) return false;

      final bool didAuth = await _auth.authenticate(
        localizedReason: 'Authenticate to continue',
        options: const AuthenticationOptions(
          biometricOnly: true, // only fingerprint / face
        ),
      );
      return didAuth;
    } on PlatformException {
      // print(e); // for debugging
      return false;
    }
  }
}
