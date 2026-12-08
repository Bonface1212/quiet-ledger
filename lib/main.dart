import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app/quiet_ledger_app.dart';
import 'models/debt.dart';
import 'models/ledger_entry.dart';
import 'services/finance_workspace_service.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(DebtAdapter());
  Hive.registerAdapter(LedgerEntryAdapter());
  await Hive.openBox<Debt>('debtsBox');
  await Hive.openBox<LedgerEntry>('ledgerEntriesBox');
  await Hive.openBox<dynamic>(FinanceWorkspaceService.boxName);
  final finance = FinanceWorkspaceService(
    box: Hive.box<dynamic>(FinanceWorkspaceService.boxName),
    entries: Hive.box<LedgerEntry>('ledgerEntriesBox'),
    debts: Hive.box<Debt>('debtsBox'),
  );
  await finance.archiveCompletedMonths();
  await NotificationService.initialize();
  runApp(const ProviderScope(child: QuietLedgerApp()));
}
