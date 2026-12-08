import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:quiet_ledger/app/quiet_ledger_app.dart';
import 'package:quiet_ledger/models/debt.dart';
import 'package:quiet_ledger/models/ledger_entry.dart';
import 'package:quiet_ledger/services/finance_workspace_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  setUpAll(() async {
    Hive.init('test/hive_testing');
    Hive.registerAdapter(DebtAdapter());
    Hive.registerAdapter(LedgerEntryAdapter());
    await Hive.openBox<Debt>('debtsBox');
    await Hive.openBox<LedgerEntry>('ledgerEntriesBox');
    await Hive.openBox<dynamic>(FinanceWorkspaceService.boxName);
  });

  tearDownAll(() async {
    await Hive.close();
  });

  testWidgets('Quiet Ledger dashboard loads', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: QuietLedgerApp()),
    );

    expect(find.text('Let’s get you\nfinancially clear.'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
    expect(find.text('Plans'), findsOneWidget);
  });
}
