import 'package:flutter/material.dart';

import '../services/app_lock_service.dart';
import '../theme/app_theme.dart';

class AppLockGate extends StatefulWidget {
  final Widget child;
  const AppLockGate({super.key, required this.child});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate>
    with WidgetsBindingObserver {
  bool unlocked = true;
  bool checking = false;
  String? error;

  @override
  void initState() {
    super.initState();
    unlocked = !AppLockService.isEnabled;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  Future<void> _authenticate() async {
    if (checking || !mounted) return;
    if (!AppLockService.isEnabled) {
      setState(() {
        unlocked = true;
        error = null;
      });
      return;
    }
    setState(() {
      checking = true;
      unlocked = false;
      error = null;
    });
    try {
      final passed = await AppLockService.authenticate();
      if (!mounted) return;
      setState(() {
        unlocked = passed;
        checking = false;
        error = passed ? null : 'Authentication was not completed.';
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        unlocked = false;
        checking = false;
        error = exception.toString();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (AppLockService.isEnabled && mounted) {
        setState(() {
          unlocked = false;
          error = null;
        });
      }
    } else if (state == AppLifecycleState.resumed && !unlocked) {
      _authenticate();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (unlocked || !AppLockService.isEnabled) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        Scaffold(
          backgroundColor: AppTheme.cream,
          body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppTheme.navy,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Quiet Ledger is locked',
                  style: TextStyle(
                    color: AppTheme.navy,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Authenticate with your fingerprint, face, or device screen lock to view your financial records.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.muted, fontSize: 12),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 11),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: checking ? null : _authenticate,
                  icon: checking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.fingerprint_rounded),
                  label: Text(checking ? 'Checking…' : 'Unlock Quiet Ledger'),
                ),
              ],
            ),
          ),
        ),
          ),
        ),
      ],
    );
  }
}
