import 'package:flutter_test/flutter_test.dart';
import 'package:quiet_ledger/app/quiet_ledger_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('Quiet Ledger requires authentication before showing dashboard', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: QuietLedgerApp()),
    );
    await tester.pump();

    // Authentication starts asynchronously after the first frame. The lock
    // screen must be visible and the financial dashboard must remain hidden.
    expect(find.text('Quiet Ledger is locked'), findsOneWidget);
    expect(find.text('Let’s get you\nfinancially clear.'), findsNothing);
  });
}
