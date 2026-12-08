import 'package:local_auth/local_auth.dart';

class AppLockService {
  static final LocalAuthentication _auth = LocalAuthentication();

  // Device authentication is mandatory in Quiet Ledger.
  static bool get isEnabled => true;

  static Future<bool> enable() async => authenticate();

  static Future<void> disable() async {
    throw StateError('Quiet Ledger security cannot be disabled.');
  }

  static Future<bool> authenticate() async {
    final supported = await _auth.isDeviceSupported();
    if (!supported) {
      throw StateError(
        'Set up a fingerprint, face unlock, PIN, pattern, or password in your phone settings first.',
      );
    }
    return _auth.authenticate(
      localizedReason: 'Unlock Quiet Ledger to view your private financial records.',
      options: const AuthenticationOptions(
        biometricOnly: false,
        stickyAuth: true,
      ),
    );
  }
}
