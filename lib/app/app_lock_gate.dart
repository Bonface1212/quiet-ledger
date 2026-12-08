import 'dart:async';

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
  bool unlocked = false;
  bool checking = false;
  bool showingSplash = false;
  bool wasBackgrounded = false;
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  Future<void> _authenticate() async {
    if (checking || unlocked || !mounted) return;
    setState(() {
      checking = true;
      showingSplash = false;
      error = null;
    });
    try {
      final passed = await AppLockService.authenticate();
      if (!mounted) return;
      if (!passed) {
        setState(() {
          checking = false;
          unlocked = false;
          error = 'Authentication was not completed. Try again to continue.';
        });
        return;
      }
      setState(() {
        showingSplash = true;
        error = null;
      });
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      if (!mounted) return;
      setState(() {
        showingSplash = false;
        checking = false;
        unlocked = true;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        checking = false;
        unlocked = false;
        showingSplash = false;
        error = exception.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ignore inactive: Android can emit it while displaying the system
    // fingerprint/PIN dialog. Lock only when the app is actually backgrounded.
    if (state == AppLifecycleState.paused && !checking && unlocked) {
      wasBackgrounded = true;
      setState(() {
        unlocked = false;
        showingSplash = false;
        error = null;
      });
    } else if (state == AppLifecycleState.resumed &&
        wasBackgrounded &&
        !checking) {
      wasBackgrounded = false;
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
    if (unlocked) return widget.child;
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: SafeArea(
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: showingSplash
                ? _brandSplash()
                : _lockScreen(),
          ),
        ),
      ),
    );
  }

  Widget _brandSplash() => Column(
        key: const ValueKey('brand-splash'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/quiet_ledger_logo.png',
            width: 116,
            height: 116,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 18),
          const Text(
            'Quiet Ledger',
            style: TextStyle(
              color: AppTheme.navy,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              letterSpacing: -.6,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your money. Clearer.',
            style: TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
        ],
      );

  Widget _lockScreen() => Padding(
        key: const ValueKey('lock-screen'),
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: AppTheme.navy,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.fingerprint_rounded,
                color: Colors.white,
                size: 42,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Quiet Ledger is locked',
              style: TextStyle(
                color: AppTheme.navy,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Use your fingerprint or your phone screen-lock PIN, pattern, or password to continue.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.5),
            ),
            if (error != null) ...[
              const SizedBox(height: 14),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red, fontSize: 11),
              ),
            ],
            const SizedBox(height: 22),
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
                  : const Icon(Icons.lock_open_rounded),
              label: Text(checking ? 'Authenticating…' : 'Unlock Quiet Ledger'),
            ),
          ],
        ),
      );
}
