import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:quiet_ledger/models/debt.dart';
import 'package:quiet_ledger/models/ledger_entry.dart';
import 'package:quiet_ledger/services/finance_workspace_service.dart';

void main() {
  late Box<dynamic> workspace;
  late Box<LedgerEntry> entries;
  late Box<Debt> debts;
  late FinanceWorkspaceService service;

  setUpAll(() async {
    Hive.init('test/finance_workspace_testing');
    Hive.registerAdapter(DebtAdapter());
    Hive.registerAdapter(LedgerEntryAdapter());
    workspace = await Hive.openBox<dynamic>(FinanceWorkspaceService.boxName);
    entries = await Hive.openBox<LedgerEntry>('ledgerEntriesBox');
    debts = await Hive.openBox<Debt>('debtsBox');
  });

  setUp(() async {
    await workspace.clear();
    await entries.clear();
    await debts.clear();
    service = FinanceWorkspaceService(box: workspace, entries: entries, debts: debts);
  });

  tearDownAll(() async {
    await Hive.close();
  });

  test('budgets and savings goals persist with contributions', () async {
    await service.addBudget(name: 'Food', category: 'Food', limit: 12000);
    await service.addGoal(name: 'Laptop', target: 50000, initialSaved: 5000);
    final goal = service.goals.single;
    await service.contributeToGoal(goal['id'] as String, 2500);

    expect(service.budgets.single['limit'], 12000);
    expect(service.goals.single['saved'], 7500);
  });

  test('lending and borrowing repayments cannot exceed outstanding balance', () async {
    await service.addLoan(person: 'Alex', direction: 'lent', amount: 10000);
    final loan = service.loans.single;
    await service.recordRepayment(loan['id'] as String, 3000);

    expect(service.loans.single['repaid'], 3000);
    await expectLater(
      service.recordRepayment(loan['id'] as String, 8000),
      throwsArgumentError,
    );
  });

  test('completed months are archived without deleting source records', () async {
    entries.add(LedgerEntry(
      title: 'Salary', category: 'Salary', type: 'income',
      amount: 25000, date: DateTime(2026, 11, 10),
    ));
    await service.archiveCompletedMonths(now: DateTime(2026, 12, 8));

    expect(service.archives, hasLength(1));
    expect(service.archives.single['month'], '2026-11');
    expect((service.archives.single['transactions'] as List), hasLength(1));
    expect(entries.values, hasLength(1));
  });
}
