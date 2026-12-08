import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ledger_entry.dart';
import '../models/debt.dart';
import '../theme/app_theme.dart';
import '../providers/ledger_provider.dart';
import '../providers/debt_provider.dart';
import 'add_transaction_screen.dart';
import 'add_debt_screen.dart';
import 'finance_workspace_screen.dart';
import 'notifications_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'edit_transaction_screen.dart';
import '../services/finance_workspace_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  Timer? _archiveTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _archiveCompletedMonths();
    _archiveTimer = Timer.periodic(const Duration(minutes: 30), (_) => _archiveCompletedMonths());
  }

  Future<void> _archiveCompletedMonths() async {
    if (!Hive.isBoxOpen(FinanceWorkspaceService.boxName) ||
        !Hive.isBoxOpen('ledgerEntriesBox') || !Hive.isBoxOpen('debtsBox')) return;
    final service = FinanceWorkspaceService(
      box: Hive.box<dynamic>(FinanceWorkspaceService.boxName),
      entries: Hive.box<LedgerEntry>('ledgerEntriesBox'),
      debts: Hive.box<Debt>('debtsBox'),
    );
    await service.archiveCompletedMonths();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _archiveCompletedMonths();
    }
  }

  @override
  void dispose() {
    _archiveTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  int tab = 0;
  String _recordSearch = '';
  String _recordFilter = 'All';
  String money(double n) {
    final raw = n.round().toString();
    return 'KSh ${raw.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}';
  }

  String get greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening';
  }

  String get monthName {
    const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
    return months[DateTime.now().month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(ledgerEntriesProvider);
    final debts = ref.watch(debtListProvider);
    final now = DateTime.now();
    final month = entries.where((e) => e.date.year == now.year && e.date.month == now.month).toList();
    final income = month.where((e) => e.type == 'income').fold<double>(0, (s,e) => s + e.amount);
    final expense = month.where((e) => e.type == 'expense').fold<double>(0, (s,e) => s + e.amount);
    final oldLent = debts.where((d) => !d.isSettled && d.type == 'money').fold<double>(0, (s,d) => s + (d.amount ?? 0));
    final finance = FinanceWorkspaceService(
      box: Hive.box<dynamic>(FinanceWorkspaceService.boxName),
      entries: Hive.box<LedgerEntry>('ledgerEntriesBox'),
      debts: Hive.box<Debt>('debtsBox'),
    );
    final workspaceLent = finance.loans.where((loan) => loan['direction'] == 'lent').fold<double>(0, (sum, loan) => sum + ((loan['amount'] as num).toDouble() - (loan['repaid'] as num).toDouble()));
    final workspaceBorrowed = finance.loans.where((loan) => loan['direction'] == 'borrowed').fold<double>(0, (sum, loan) => sum + ((loan['amount'] as num).toDouble() - (loan['repaid'] as num).toDouble()));
    final lent = oldLent + workspaceLent;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(child: IndexedStack(index: tab, children: [
        overview(income, expense, lent, workspaceBorrowed, entries, month.length),
        debtPage(debts, lent),
        const FinanceWorkspaceScreen(initialTab: 4),
        profilePage(),
      ])),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateOptions,
        backgroundColor: const Color(0xFF31966B),
        foregroundColor: Colors.white,
        elevation: 5,
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surface,
        elevation: 10,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: SizedBox(height: 62, child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(0, Icons.home_rounded, 'Home'),
            _navItem(1, Icons.receipt_long_rounded, 'Records'),
            const SizedBox(width: 54),
            _navItem(2, Icons.bar_chart_rounded, 'Reports'),
            _navItem(3, Icons.person_outline_rounded, 'Profile'),
          ],
        )),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) => InkWell(
    onTap: () => setState(() => tab = index),
    borderRadius: BorderRadius.circular(14),
    child: SizedBox(width: 66, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 22, color: tab == index ? const Color(0xFF31966B) : Theme.of(context).colorScheme.onSurface.withValues(alpha: .55)),
      const SizedBox(height: 3),
      Text(label, style: TextStyle(fontSize: 10, fontWeight: tab == index ? FontWeight.w900 : FontWeight.w600, color: tab == index ? const Color(0xFF31966B) : Theme.of(context).colorScheme.onSurface.withValues(alpha: .55))),
    ])),
  );

  void _showCreateOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Add a new record', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          ListTile(leading: const Icon(Icons.handshake_rounded, color: Color(0xFF31966B)), title: const Text('Money lent or borrowed'), subtitle: const Text('Create a person repayment record'), onTap: () { Navigator.pop(sheetContext); Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 2))); }),
          ListTile(leading: const Icon(Icons.south_west_rounded, color: Color(0xFF31966B)), title: const Text('Income'), subtitle: const Text('Record money received'), onTap: () { Navigator.pop(sheetContext); addTransaction(); }),
          ListTile(leading: const Icon(Icons.north_east_rounded, color: AppTheme.orange), title: const Text('Expense'), subtitle: const Text('Record money spent'), onTap: () { Navigator.pop(sheetContext); addTransaction(); }),
        ]),
      )),
    );
  }

  Widget profilePage() => ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 110), children: [
    _heading('Profile', 'Your account and app preferences'),
    const SizedBox(height: 18),
    Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: AppTheme.navy, borderRadius: BorderRadius.circular(22)), child: Row(children: [
      const CircleAvatar(radius: 27, backgroundColor: Colors.white24, child: Icon(Icons.person_rounded, color: Colors.white, size: 29)),
      const SizedBox(width: 13),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Quiet Ledger user', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
        SizedBox(height: 4),
        Text('Personal finance workspace', style: TextStyle(color: Colors.white70, fontSize: 11)),
      ])),
      const Icon(Icons.verified_rounded, color: Color(0xFF9DE0B7)),
    ])),
    const SizedBox(height: 22),
    const Text('PREFERENCES', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
    const SizedBox(height: 8),
    ValueListenableBuilder(
      valueListenable: Hive.box<dynamic>(FinanceWorkspaceService.boxName).listenable(),
      builder: (context, box, _) {
        final isDark = box.get('themeMode', defaultValue: 'light') == 'dark';
        return SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          secondary: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
          title: const Text('Dark appearance'),
          subtitle: Text(isDark ? 'Dark theme is active' : 'Light theme is active'),
          value: isDark,
          activeThumbColor: const Color(0xFF31966B),
          onChanged: (value) => box.put('themeMode', value ? 'dark' : 'light'),
          tileColor: Theme.of(context).cardTheme.color,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        );
      },
    ),
    const SizedBox(height: 12),
    const Text('DATA & PRIVACY', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
    const SizedBox(height: 8),
    _profileTile(Icons.backup_outlined, 'Backup & restore', 'Protect or restore your records', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 6)))),
    _profileTile(Icons.lock_outline_rounded, 'Security & app lock', 'Manage your private finance workspace', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 7)))),
    _profileTile(Icons.calendar_month_outlined, 'Budgets, savings & reminders', 'Manage your financial plans', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 0)))),
    _profileTile(Icons.picture_as_pdf_outlined, 'Monthly statements', 'View and export monthly PDF records', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 5)))),
    const SizedBox(height: 20),
    Center(child: Text('QUIET LEDGER', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .45), fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 10))),
  ]);

  Widget _profileTile(IconData icon, String title, String subtitle, VoidCallback onTap) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon, color: const Color(0xFF31966B)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 10)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );

  void addTransaction() => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTransactionScreen()));
  void addDebt() => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddDebtScreen()));

  Widget overview(double income, double expense, double lent, double borrowed, List<LedgerEntry> entries, int monthCount) {
    final recent = [...entries]..sort((a,b) => b.date.compareTo(a.date));
    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 112), children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(greeting, style: const TextStyle(color: Color(0xFF85899A), fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text('Let’s get you\nfinancially clear.', style: TextStyle(color: AppTheme.navy, fontSize: 26, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: -.8)),
        ])),
        PopupMenuButton<String>(
          tooltip: 'Appearance',
          icon: Icon(
            Theme.of(context).brightness == Brightness.dark
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded,
            color: AppTheme.navy,
          ),
          onSelected: (mode) async {
            await Hive.box<dynamic>(FinanceWorkspaceService.boxName).put('themeMode', mode);
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'light', child: Row(children: [Icon(Icons.light_mode_outlined), SizedBox(width: 10), Text('Light theme')])),
            PopupMenuItem(value: 'dark', child: Row(children: [Icon(Icons.dark_mode_outlined), SizedBox(width: 10), Text('Dark theme')])),
          ],
        ),
        ValueListenableBuilder(
          valueListenable: Hive.box<dynamic>(FinanceWorkspaceService.boxName).listenable(),
          builder: (context, box, _) {
            final alerts = (box.get('notifications', defaultValue: <dynamic>[]) as List)
                .where((item) => (item as Map)['read'] != true).length;
            return InkWell(
              borderRadius: BorderRadius.circular(17),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFECE5DB))),
                child: Stack(clipBehavior: Clip.none, children: [
                  const Center(child: Icon(Icons.notifications_none_rounded, color: AppTheme.navy)),
                  if (alerts > 0) Positioned(
                    right: -4, top: -4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: const BoxDecoration(color: AppTheme.orange, shape: BoxShape.circle),
                      child: Text(alerts > 99 ? '99+' : '$alerts', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ]),
              ),
            );
          },
        ),
      ]),
      const SizedBox(height: 23),
      _balanceCard(lent, borrowed),
      const SizedBox(height: 23),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Your money at a glance', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 17)),
        Text(monthName, style: const TextStyle(color: Color(0xFF85899A), fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 12),
      _flowCard(income, expense),
      const SizedBox(height: 23),
      const Text('Quick actions', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 17)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _action(Icons.north_east_rounded, 'Lend', 'Give money', const Color(0xFFE8F1E9), const Color(0xFF287A58), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 2))))),
        const SizedBox(width: 7),
        Expanded(child: _action(Icons.south_west_rounded, 'Borrow', 'Receive money', const Color(0xFFE9ECF6), AppTheme.navy, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 2))))),
        const SizedBox(width: 7),
        Expanded(child: _action(Icons.payments_outlined, 'Repay', 'Add payment', const Color(0xFFFFE9D9), AppTheme.orange, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 2))))),
        const SizedBox(width: 7),
        Expanded(child: _action(Icons.receipt_long_rounded, 'Records', 'View all', const Color(0xFFE9ECF6), AppTheme.navy, onTap: () => setState(() => tab = 1))),
      ]),
      const SizedBox(height: 23),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Recent transactions', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 17)),
        TextButton(onPressed: () => setState(() => tab = 1), child: const Text('View all', style: TextStyle(color: AppTheme.orange, fontWeight: FontWeight.w800))),
      ]),
      if (recent.isEmpty) _empty('Your story starts here', 'Add your first income or expense and Quiet Ledger will bring your money into focus.')
      else ...recent.take(4).map(_entryTile),
      const SizedBox(height: 10),
      Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: const Color(0xFFFFF0E4), borderRadius: BorderRadius.circular(18)), child: Row(children: [
        const Icon(Icons.lightbulb_outline_rounded, color: AppTheme.orange),
        const SizedBox(width: 11),
        Expanded(child: Text('$monthCount entries this month · ${money(lent)} still lent out', style: const TextStyle(color: AppTheme.navy, fontSize: 11, fontWeight: FontWeight.w700))),
      ])),
    ]);
  }

  Widget _balanceCard(double lent, double borrowed) => Container(
    clipBehavior: Clip.antiAlias, padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF17244D), AppTheme.navy, Color(0xFF34477D)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(27), boxShadow: [BoxShadow(color: AppTheme.navy.withValues(alpha: .18), blurRadius: 22, offset: const Offset(0,10))]),
    child: Stack(children: [
      Positioned(right: -42, top: -55, child: Container(width: 170, height: 170, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .08), width: 24)))),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('TOTAL OUTSTANDING BALANCE', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
        const SizedBox(height: 12),
        Text(money(lent + borrowed), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -.8)),
        const SizedBox(height: 6),
        const Text('Money still to be repaid between you and others', style: TextStyle(color: Colors.white70, fontSize: 11)),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .10), borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('LENT', style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)), const SizedBox(height: 6), Text(money(lent), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900))]))),
          const SizedBox(width: 10),
          Expanded(child: Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .10), borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('BORROWED', style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)), const SizedBox(height: 6), Text(money(borrowed), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900))]))),
        ]),
      ]),
    ]),
  );
  Widget _metric(String label, double value, IconData icon, Color tint) => Row(children: [
    Icon(icon, color: tint, size: 17), const SizedBox(width: 8),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white60, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .8)),
      const SizedBox(height: 4),
      Text(money(value), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
    ])),
  ]);

  Widget _flowCard(double income, double expense) {
    final total = income + expense;
    final inFlex = total == 0 ? 1 : (income / total * 1000).round().clamp(1,1000);
    final outFlex = total == 0 ? 1 : (expense / total * 1000).round().clamp(1,1000);
    return Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(21), border: Border.all(color: const Color(0xFFECE5DB))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Where it stands', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w800, fontSize: 13)),
      const SizedBox(height: 14),
      ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(height: 9, child: Row(children: [
        Expanded(flex: inFlex, child: Container(color: const Color(0xFF4E9B72))),
        Expanded(flex: outFlex, child: Container(color: AppTheme.orange)),
      ]))),
      const SizedBox(height: 15),
      Row(children: [
        Expanded(child: _legend('Income', income, const Color(0xFF4E9B72))),
        Expanded(child: _legend('Expenses', expense, AppTheme.orange)),
      ]),
    ]));
  }

  Widget _legend(String label, double value, Color color) => Row(children: [
    Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 7),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Color(0xFF85899A), fontSize: 10)),
      const SizedBox(height: 3),
      Text(money(value), style: const TextStyle(color: AppTheme.navy, fontSize: 13, fontWeight: FontWeight.w900)),
    ])),
  ]);

  Widget _action(IconData icon, String title, String sub, Color bg, Color fg, {VoidCallback? onTap}) => InkWell(
    onTap: onTap ?? addTransaction, borderRadius: BorderRadius.circular(18),
    child: Container(padding: const EdgeInsets.fromLTRB(10,12,7,12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECE5DB))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 34, height: 34, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: fg, size: 18)),
      const SizedBox(height: 10),
      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.navy, fontSize: 10, fontWeight: FontWeight.w900)),
      const SizedBox(height: 3),
      Text(sub, style: const TextStyle(color: Color(0xFF9295A1), fontSize: 9)),
    ])),
  );

  Widget activity(List<LedgerEntry> entries) {
    final sorted = [...entries]..sort((a,b) => b.date.compareTo(a.date));
    final income = entries.where((e) => e.type == 'income').fold<double>(0,(s,e)=>s+e.amount);
    final expense = entries.where((e) => e.type == 'expense').fold<double>(0,(s,e)=>s+e.amount);
    return ListView(padding: const EdgeInsets.fromLTRB(20,24,20,112), children: [
      _heading('The movement', 'Every shilling has a story.'),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: _summary('Total income', money(income), const Color(0xFFE8F1E9), const Color(0xFF287A58))),
        const SizedBox(width: 10),
        Expanded(child: _summary('Total expenses', money(expense), const Color(0xFFFFE9D9), AppTheme.orange)),
      ]),
      const SizedBox(height: 22),
      const Text('All transactions', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 16)),
      const SizedBox(height: 12),
      if (sorted.isEmpty) _empty('Nothing recorded yet', 'Your income and spending will appear here once you add them.')
      else ...sorted.map(_entryTile),
    ]);
  }

  Widget _entryTile(LedgerEntry e) {
    final positive = e.type == 'income';
    final color = positive ? const Color(0xFF287A58) : AppTheme.orange;
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditTransactionScreen(entry: e))),
      borderRadius: BorderRadius.circular(17),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFECE5DB))),
        child: Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(14)), child: Icon(positive ? Icons.south_west_rounded : Icons.north_east_rounded, color: color, size: 19)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 4),
            Text('${e.category} · ${e.date.day}/${e.date.month}/${e.date.year}', style: const TextStyle(color: Color(0xFF9295A1), fontSize: 10)),
          ])),
          const SizedBox(width: 6),
          Text((positive ? '+' : '−') + money(e.amount), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 11)),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFFB0B2BC), size: 18),
        ]),
      ),
    );
  }

  Widget debtPage(List debts, double lent) {
    final service = FinanceWorkspaceService(box: Hive.box<dynamic>(FinanceWorkspaceService.boxName), entries: Hive.box<LedgerEntry>('ledgerEntriesBox'), debts: Hive.box<Debt>('debtsBox'));
    final all = service.loans;
    final filtered = all.where((loan) {
      final person = (loan['person'] as String).toLowerCase();
      final amount = (loan['amount'] as num).toDouble();
      final repaid = (loan['repaid'] as num).toDouble();
      final dueText = loan['dueDate'] as String?;
      final due = dueText == null ? null : DateTime.tryParse(dueText);
      final now = DateTime.now();
      final overdue = due != null && DateTime(due.year, due.month, due.day).isBefore(DateTime(now.year, now.month, now.day)) && amount > repaid;
      final status = amount <= repaid ? 'Fully Paid' : overdue ? 'Overdue' : repaid > 0 ? 'Partially Paid' : 'Pending';
      return person.contains(_recordSearch.toLowerCase()) && (_recordFilter == 'All' || status == _recordFilter);
    }).toList()..sort((a,b) => (b['createdAt'] as String).compareTo(a['createdAt'] as String));
    final total = all.length;
    final overdueCount = all.where((loan) { final dueText = loan['dueDate'] as String?; final due = dueText == null ? null : DateTime.tryParse(dueText); final now = DateTime.now(); return due != null && DateTime(due.year,due.month,due.day).isBefore(DateTime(now.year,now.month,now.day)) && (loan['amount'] as num) > (loan['repaid'] as num); }).length;
    final paidCount = all.where((loan) => (loan['amount'] as num) <= (loan['repaid'] as num)).length;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 22, 20, 110), children: [
      _heading('Your records', 'Every lending and borrowing record in one place.'),
      const SizedBox(height: 16),
      TextField(onChanged: (value) => setState(() => _recordSearch = value), decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Search by name or amount', isDense: true)),
      const SizedBox(height: 10),
      Wrap(spacing: 6, children: ['All','Pending','Partially Paid','Overdue','Fully Paid'].map((value) => ChoiceChip(label: Text(value, style: const TextStyle(fontSize: 10)), selected: _recordFilter == value, onSelected: (_) => setState(() => _recordFilter = value))).toList()),
      const SizedBox(height: 14),
      Row(children: [Expanded(child: _summary('Total records', total.toString(), const Color(0xFFE9ECF6), AppTheme.navy)), const SizedBox(width: 8), Expanded(child: _summary('Overdue', overdueCount.toString(), const Color(0xFFFCE8E6), const Color(0xFFB3261E))), Expanded(child: _summary('Fully paid', paidCount.toString(), const Color(0xFFE8F1E9), const Color(0xFF287A58)))]),
      const SizedBox(height: 18),
      Row(children: [const Expanded(child: Text('People records', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16))), TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 2))), child: const Text('Manage'))]),
      if (filtered.isEmpty) _empty('No matching records', all.isEmpty ? 'Use the green plus button to add a lending or borrowing record.' : 'Try another search or status filter.'),
      ...filtered.map((loan) {
        final amount = (loan['amount'] as num).toDouble(); final repaid = (loan['repaid'] as num).toDouble(); final balance = (amount-repaid).clamp(0,amount).toDouble();
        final dueText = loan['dueDate'] as String?; final due = dueText == null ? null : DateTime.tryParse(dueText); final now = DateTime.now();
        final overdue = due != null && DateTime(due.year,due.month,due.day).isBefore(DateTime(now.year,now.month,now.day)) && balance > 0;
        final status = balance <= .009 ? 'Fully Paid' : overdue ? 'Overdue' : repaid > 0 ? 'Partially Paid' : 'Pending';
        final color = status == 'Fully Paid' ? const Color(0xFF287A58) : status == 'Overdue' ? const Color(0xFFB3261E) : status == 'Partially Paid' ? AppTheme.orange : AppTheme.muted;
        return Card(margin: const EdgeInsets.only(bottom: 9), child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 2))), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const CircleAvatar(child: Icon(Icons.person_outline_rounded)), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(loan['person'].toString(), style: const TextStyle(fontWeight: FontWeight.w900)), Text((loan['phone'] as String? ?? '').isEmpty ? (loan['direction'] == 'lent' ? 'Money lent' : 'Money borrowed') : (loan['phone'] as String), style: const TextStyle(color: AppTheme.muted, fontSize: 10))])), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)), child: Text(status, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800)))]),
          const SizedBox(height: 12),
          Row(children: [Expanded(child: _recordAmount('Original', amount)), Expanded(child: _recordAmount('Repaid', repaid)), Expanded(child: _recordAmount('Balance', balance))]),
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: amount <= 0 ? 0 : (repaid/amount).clamp(0.0,1.0), minHeight: 6, color: const Color(0xFF31966B))),
          const SizedBox(height: 7), Text(dueText == null ? 'No due date set' : 'Due ' + dueText.split('T').first, style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
        ]))));
      }),
    ]);
  }

  Widget _recordAmount(String label, double amount) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 9)), const SizedBox(height: 3), Text(money(amount), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900))]);
  Widget plans(double income, double expense) => ListView(
    padding: const EdgeInsets.fromLTRB(20,24,20,40),
    children: [
      _heading('Make it happen', 'One place for the plans and records behind your money.'),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppTheme.navy, Color(0xFF34477D)]),
          borderRadius: BorderRadius.circular(23),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.insights_rounded, color: AppTheme.orange, size: 27),
          const SizedBox(height: 13),
          const Text('Give every shilling a direction.', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('Create budgets, build savings, track money between people, remember due dates, and keep monthly PDF records.', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5)),
          const SizedBox(height: 15),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen())),
            child: const Text('Open financial workspace'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinanceWorkspaceScreen(initialTab: 5))),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Open monthly PDF records'),
          ),
        ]),
      ),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19), border: Border.all(color: const Color(0xFFECE5DB))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Your recorded cash position', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w800, fontSize: 12)),
          const SizedBox(height: 8),
          Text(money(income-expense), style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 22)),
          const SizedBox(height: 4),
          const Text('This month’s income minus expenses. Not a bank balance.', style: TextStyle(color: Color(0xFF9295A1), fontSize: 10)),
        ]),
      ),
    ],
  );

  Widget _heading(String title, String subtitle) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(color: AppTheme.navy, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -.8)),
    const SizedBox(height: 5),
    Text(subtitle, style: const TextStyle(color: Color(0xFF85899A), fontSize: 12)),
  ]);

  Widget _summary(String title, String value, Color bg, Color fg) => Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: TextStyle(color: fg.withValues(alpha: .8), fontSize: 10, fontWeight: FontWeight.w700)),
    const SizedBox(height: 8),
    Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w900)),
  ]));

  Widget _empty(String title, String message) => Container(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFECE5DB))), child: Column(children: [
    Container(width: 54, height: 54, decoration: BoxDecoration(color: AppTheme.orange.withValues(alpha: .12), borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.auto_awesome_rounded, color: AppTheme.orange, size: 25)),
    const SizedBox(height: 13),
    Text(title, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 14)),
    const SizedBox(height: 6),
    Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF85899A), fontSize: 11, height: 1.5)),
  ]));
}
