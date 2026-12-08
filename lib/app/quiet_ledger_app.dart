import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../screens/home_screen.dart';
import 'app_lock_gate.dart';
import '../theme/app_theme.dart';
import '../services/finance_workspace_service.dart';

class QuietLedgerApp extends StatelessWidget {
  const QuietLedgerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final box = Hive.box<dynamic>(FinanceWorkspaceService.boxName);
    return ValueListenableBuilder(
      valueListenable: box.listenable(keys: const ['themeMode']),
      builder: (context, _, __) {
        final isDark = box.get('themeMode', defaultValue: 'light') == 'dark';
        return MaterialApp(
          title: 'Quiet Ledger',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: const HomeScreen(),
          builder: (context, child) => AppLockGate(
            child: child ?? const SizedBox.shrink(),
          ),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
