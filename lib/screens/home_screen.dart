import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ledger_entry.dart';
import '../theme/app_theme.dart';
import '../providers/ledger_provider.dart';
import '../providers/debt_provider.dart';
import 'add_transaction_screen.dart';
import 'add_debt_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int tab = 0;
  String money(double n) => 'KSh ' + n.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(ledgerEntriesProvider);
    final debts = ref.watch(debtListProvider);
    final now = DateTime.now();
    final month = entries.where((e) => e.date.year == now.year && e.date.month == now.month);
    final income = month.where((e) => e.type == 'income').fold<double>(0, (s, e) => s + e.amount);
    final expense = month.where((e) => e.type == 'expense').fold<double>(0, (s, e) => s + e.amount);
    final lent = debts.where((d) => !d.isSettled && d.type == 'money').fold<double>(0, (s, d) => s + (d.amount ?? 0));

    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.account_balance_wallet_rounded, size: 25),
          SizedBox(width: 9),
          Text('Quiet Ledger', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
      ),
      body: IndexedStack(index: tab, children: [
        overview(income, expense, lent, entries),
        activity(entries),
        debtPage(debts, lent),
        plans(income, expense),
      ]),
      floatingActionButton: tab == 0 || tab == 1
          ? FloatingActionButton.extended(onPressed: addTransaction, icon: const Icon(Icons.add), label: const Text('Add entry'))
          : tab == 2
              ? FloatingActionButton.extended(onPressed: addDebt, icon: const Icon(Icons.person_add_alt_1), label: const Text('Add debt'))
              : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Activity'),
          NavigationDestination(icon: Icon(Icons.people_alt_outlined), selectedIcon: Icon(Icons.people_alt), label: 'Debts'),
          NavigationDestination(icon: Icon(Icons.track_changes_outlined), selectedIcon: Icon(Icons.track_changes), label: 'Plans'),
        ],
      ),
    );
  }

  void addTransaction() => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTransactionScreen()));
  void addDebt() => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddDebtScreen()));

  Widget overview(double income, double expense, double lent, List<LedgerEntry> entries) {
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 100), children: [
      const Text('YOUR MONEY, CLEARLY.', style: TextStyle(letterSpacing: 1.7, fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.navy)),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppTheme.navy, Color(0xFF34477D)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Net cash flow · This month', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 10),
          Text(money(income - expense), style: const TextStyle(color: Colors.white, fontSize: 29, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: metric('Income', income, Icons.south_west)),
            Expanded(child: metric('Expenses', expense, Icons.north_east)),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: smallCard('Outstanding lent', money(lent), Icons.call_received)),
        const SizedBox(width: 12),
        Expanded(child: smallCard('Transactions', entries.length.toString(), Icons.receipt_long)),
      ]),
      const SizedBox(height: 24),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Recent activity', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        TextButton(onPressed: () => setState(() => tab = 1), child: const Text('See all')),
      ]),
      if (entries.isEmpty) empty('No transactions yet', 'Add income and expenses to see your financial picture.')
      else ...entries.take(5).map(entryTile),
    ]);
  }

  Widget metric(String label, double value, IconData icon) => Row(children: [
    Icon(icon, color: Colors.white70, size: 17),
    const SizedBox(width: 7),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      Text(money(value), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
    ])),
  ]);

  Widget smallCard(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE9E1D6))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const AppTheme.navy),
      const SizedBox(height: 12),
      Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      Text(label, style: const TextStyle(color: Color(0xFF68718A), fontSize: 12)),
    ]),
  );

  Widget activity(List<LedgerEntry> entries) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
    children: [
      Text('Activity', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
      const Text('Your income and spending, in one place.', style: TextStyle(color: Color(0xFF78827D))),
      const SizedBox(height: 18),
      if (entries.isEmpty) empty('Nothing recorded yet', 'Saved transactions will appear here.')
      else ...entries.map(entryTile),
    ],
  );

  Widget entryTile(LedgerEntry e) {
    final positive = e.type == 'income';
    return Card(
      color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE9E1D6))),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: positive ? const Color(0xFFECEFF7) : const Color(0xFFFFE9D9),
          child: Icon(positive ? Icons.south_west : Icons.north_east, color: positive ? const Color(0xFF287A58) : const AppTheme.orange),
        ),
        title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(e.category + ' · ' + e.date.day.toString() + '/' + e.date.month.toString() + '/' + e.date.year.toString()),
        trailing: Text((positive ? '+' : '-') + money(e.amount), style: TextStyle(fontWeight: FontWeight.w800, color: positive ? const Color(0xFF287A58) : const Color(0xFFB85A4D))),
      ),
    );
  }

  Widget debtPage(List debts, double lent) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text('People & lending', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
      const Text('Quietly remember money and items you lend.', style: TextStyle(color: Color(0xFF78827D))),
      const SizedBox(height: 18),
      smallCard('Outstanding money lent', money(lent), Icons.account_balance_wallet_outlined),
      const SizedBox(height: 12),
      ...debts.map((d) => Card(color: Colors.white, elevation: 0, child: ListTile(
        leading: Icon(d.isSettled ? Icons.check_circle_outline : Icons.schedule, color: d.isSettled ? Colors.green : Colors.orange),
        title: Text(d.personName),
        subtitle: Text(d.type == 'money' ? money(d.amount ?? 0) : (d.itemName ?? 'Item')),
        trailing: Text(d.isSettled ? 'Settled' : 'Pending'),
      ))),
      if (debts.isEmpty) empty('No lending records', 'Add someone you have lent money or an item to.'),
    ],
  );

  Widget plans(double income, double expense) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text('Budgets & goals', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
      const Text('Make a plan for the money you earn.', style: TextStyle(color: Color(0xFF78827D))),
      const SizedBox(height: 18),
      planCard(Icons.pie_chart_outline, 'Monthly budgets', 'Set spending limits by category and monitor progress.'),
      const SizedBox(height: 12),
      planCard(Icons.savings_outlined, 'Savings goals', 'Choose a target and track how close you are.'),
      const SizedBox(height: 20),
      smallCard('Available this month', money(income - expense), Icons.savings),
      const SizedBox(height: 8),
      const Text('Income minus recorded expenses. This is not a bank balance.', style: TextStyle(color: Color(0xFF78827D), fontSize: 12)),
    ],
  );

  Widget planCard(IconData icon, String title, String description) => Card(
    color: Colors.white, elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFE9EEEB))),
    child: ListTile(
      contentPadding: const EdgeInsets.all(16),
      leading: CircleAvatar(backgroundColor: const Color(0xFFECEFF7), child: Icon(icon, color: const AppTheme.navy)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(description + '\nComing in the next development step'),
      isThreeLine: true,
    ),
  );

  Widget empty(String title, String message) => Container(
    padding: const EdgeInsets.all(26),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
    child: Column(children: [
      const Icon(Icons.auto_awesome_outlined, size: 34, color: Color(0xFF7C86A0)),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF78827D))),
    ]),
  );
}
