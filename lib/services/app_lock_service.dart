import 'package:hive/hive.dart';
import 'package:local_auth/local_auth.dart';

import 'finance_workspace_service.dart';

class AppLockService {
  static final LocalAuthentication _auth = LocalAuthentication();

  static bool get isEnabled =>
      Hive.box<dynamic>(FinanceWorkspaceService.boxName)
          .get('appLockEnabled', defaultValue: false) as bool;

  static Future<bool> enable() async {
    final supported = await _auth.isDeviceSupported();
    if (!supported) {
      throw StateError('Set up a screen lock, fingerprint, or face unlock on this device first.');
    }
    final passed = await _auth.authenticate(
      localizedReason: 'Confirm your device identity to protect Quiet Ledger.',
      options: const AuthenticationOptions(
        biometricOnly: false,
        stickyAuth: true,
      ),
    );
    if (passed) {
      await Hive.box<dynamic>(FinanceWorkspaceService.boxName)
          .put('appLockEnabled', true);
    }
    return passed;
  }

  static Future<void> disable() async {
    await Hive.box<dynamic>(FinanceWorkspaceService.boxName)
        .put('appLockEnabled', false);
  }

  static Future<bool> authenticate() async {
    if (!isEnabled) return true;
    return _auth.authenticate(
      localizedReason: 'Unlock your private financial records.',
      options: const AuthenticationOptions(
        biometricOnly: false,
        stickyAuth: true,
      ),
    );
  }
}
