import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiet_ledger/app/quiet_ledger_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:quiet_ledger/services/finance_workspace_service.dart';

void main() {
  late Directory hiveDirectory;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    hiveDirectory = await Directory.systemTemp.createTemp('quiet-ledger-widget-test-');
    Hive.init(hiveDirectory.path);
    await Hive.openBox<dynamic>(FinanceWorkspaceService.boxName);
  });

  tearDownAll(() async {
    await Hive.close();
    if (await hiveDirectory.exists()) {
      await hiveDirectory.delete(recursive: true);
    }
  });

  testWidgets('Quiet Ledger requires authentication before showing dashboard', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: QuietLedgerApp()),
    );
    await tester.pump();

    // Authentication starts asynchronously after the first frame. The lock
    // screen must be visible and the financial dashboard must remain hidden.
    expect(find.text('Quiet Ledger is locked'), findsOneWidget);
    expect(find.text('Let’s get you\\nfinancially clear.'), findsNothing);
  });
}
