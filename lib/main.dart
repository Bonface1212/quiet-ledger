import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app/quiet_ledger_app.dart';
import 'models/debt.dart';
import 'models/ledger_entry.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(DebtAdapter());
  Hive.registerAdapter(LedgerEntryAdapter());
  await Hive.openBox<Debt>('debtsBox');
  await Hive.openBox<LedgerEntry>('ledgerEntriesBox');
  runApp(const ProviderScope(child: QuietLedgerApp()));
}
