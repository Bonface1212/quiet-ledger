import 'package:flutter/material.dart';
import '../screens/home_screen.dart';
import 'app_lock_gate.dart';
import '../theme/app_theme.dart';

class QuietLedgerApp extends StatelessWidget {
  const QuietLedgerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quiet Ledger',
      theme: AppTheme.lightTheme,
      home: const HomeScreen(),
      builder: (context, child) => AppLockGate(
        child: child ?? const SizedBox.shrink(),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
