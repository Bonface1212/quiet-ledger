import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:printing/printing.dart';
import '../models/debt.dart';
import '../models/ledger_entry.dart';
import '../services/finance_workspace_service.dart';
import '../services/backup_service.dart';
import '../services/app_lock_service.dart';
import '../providers/ledger_provider.dart';
import '../providers/debt_provider.dart';
import '../services/monthly_pdf_service.dart';
import '../theme/app_theme.dart';

class FinanceWorkspaceScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const FinanceWorkspaceScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<FinanceWorkspaceScreen> createState() => _FinanceWorkspaceScreenState();
}

class _FinanceWorkspaceScreenState extends ConsumerState<FinanceWorkspaceScreen> {
  late final FinanceWorkspaceService service;
  bool busy = false;
  bool appLockEnabled = false;
  DateTime selectedReminderDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    appLockEnabled = AppLockService.isEnabled;
    service = FinanceWorkspaceService(
      box: Hive.box<dynamic>(FinanceWorkspaceService.boxName),
      entries: Hive.box<LedgerEntry>('ledgerEntriesBox'),
      debts: Hive.box<Debt>('debtsBox'),
    );
    service.archiveCompletedMonths();
  }

  String money(num value) => 'KSh ${value.toStringAsFixed(2)}';
  void refresh() => setState(() {});

  Future<void> _download(Map<String, dynamic> report) async {
    setState(() => busy = true);
    try {
      final bytes = await MonthlyPdfService.build(report);
      await Printing.layoutPdf(
        name: 'Quiet-Ledger-${report['month']}.pdf',
        onLayout: (_) async => bytes,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create PDF: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> _textDialog(String title, String label, {String? initial}) async {
    final controller = TextEditingController(text: initial ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, autofocus: true, decoration: InputDecoration(labelText: label)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (controller.text.trim().isNotEmpty) Navigator.pop(context, controller.text.trim());
          }, child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<double?> _amountDialog(String title, String label, {double? maximum}) async {
    final controller = TextEditingController();
    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label, helperText: maximum == null ? null : 'Maximum: ${money(maximum)}'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            final value = double.tryParse(controller.text.trim());
            if (value != null && value > 0 && (maximum == null || value <= maximum)) Navigator.pop(context, value);
          }, child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _addBudget() async {
    final name = await _textDialog('New budget', 'Budget name');
    if (name == null || !mounted) return;
    final limit = await _amountDialog('Set spending limit', 'Monthly limit (KSh)');
    if (limit == null || !mounted) return;
    final category = await _textDialog('Choose category', 'Use an expense category, e.g. Food');
    if (category == null) return;
    await service.addBudget(name: name, category: category, limit: limit);
    refresh();
  }

  Future<void> _addGoal() async {
    final name = await _textDialog('New savings goal', 'What are you saving for?');
    if (name == null || !mounted) return;
    final target = await _amountDialog('Set your target', 'Target amount (KSh)');
    if (target == null || !mounted) return;
    final saved = await _amountDialog('Starting amount', 'Already saved (KSh)') ?? 0;
    await service.addGoal(name: name, target: target, initialSaved: saved);
    refresh();
  }

  Future<void> _addLoan() async {
    final person = await _textDialog('New record', 'Person full name');
    if (person == null || !mounted) return;
    final phone = await _textDialog('Phone number', 'Optional contact number') ?? '';
    if (!mounted) return;
    final amount = await _amountDialog('Record amount', 'Amount (KSh)');
    if (amount == null || !mounted) return;
    String direction = 'lent';
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Which direction?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.north_east), title: const Text('I lent money'), onTap: () => Navigator.pop(context, 'lent')),
          ListTile(leading: const Icon(Icons.south_west), title: const Text('I borrowed money'), onTap: () => Navigator.pop(context, 'borrowed')),
        ]),
      ),
    );
    if (selected == null) return;
    direction = selected;
    final note = await _textDialog('Add a note', 'Optional details') ?? '';
    final dueDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Optional repayment due date',
    );
    await service.addLoan(
      person: person,
      phone: phone,
      direction: direction,
      amount: amount,
      dueDate: dueDate,
      note: note,
    );
    refresh();
  }

  Future<void> _addReminder() async {
    final title = await _textDialog('New payment reminder', 'What should you remember?');
    if (title == null || !mounted) return;
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null) return;
    final amount = await _amountDialog('Reminder amount', 'Amount (KSh)') ;
    final note = await _textDialog('Reminder note', 'Optional note') ?? '';
    await service.addReminder(title: title, dueDate: date, amount: amount, note: note);
    refresh();
  }

  Future<void> _repay(Map<String, dynamic> loan) async {
    final principal = (loan['amount'] as num).toDouble();
    final repaid = (loan['repaid'] as num).toDouble();
    final amount = await _amountDialog('Record repayment', 'Amount (KSh)', maximum: (principal - repaid).clamp(0, principal).toDouble());
    if (amount == null) return;
    await service.recordRepayment(loan['id'] as String, amount);
    final remaining = ((loan['amount'] as num).toDouble() - (loan['repaid'] as num).toDouble() - amount).clamp(0, (loan['amount'] as num).toDouble()).toDouble();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(remaining <= 0.009 ? 'Record settled. The full amount has been repaid. Status: Fully Paid.' : 'Repayment recorded. KSh ${amount.toStringAsFixed(2)} received. KSh ${remaining.toStringAsFixed(2)} remaining. Status: Partially Paid.')));
    refresh();
  }

  List<Map<String, dynamic>> _loansForMonth(DateTime month) {
    final result = <Map<String, dynamic>>[];
    final monthStart = DateTime(month.year, month.month, 1);
    final monthEnd = DateTime(month.year, month.month + 1, 1);
    for (final loan in service.loans) {
      final created = DateTime.parse(loan['createdAt'] as String);
      if (!created.isBefore(monthEnd)) continue;
      final allRepayments = List<Map<String, dynamic>>.from(
        (loan['repayments'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)),
      );
      final repaymentsToDate = allRepayments.where((item) =>
        DateTime.parse(item['date'] as String).isBefore(monthEnd)
      ).toList();
      final repaymentsThisMonth = repaymentsToDate.where((item) {
        final date = DateTime.parse(item['date'] as String);
        return !date.isBefore(monthStart);
      }).toList();
      final repaidThisMonth = repaymentsThisMonth.fold<double>(
        0, (sum, item) => sum + (item['amount'] as num).toDouble(),
      );
      final repaidToDate = repaymentsToDate.fold<double>(
        0, (sum, item) => sum + (item['amount'] as num).toDouble(),
      );
      final principal = (loan['amount'] as num).toDouble();
      result.add({
        ...loan,
        'repaid': repaidThisMonth,
        'outstanding': (principal - repaidToDate).clamp(0, principal),
        'repayments': repaymentsThisMonth,
      });
    }
    return result;
  }

  List<Map<String, dynamic>> _budgetsForMonth(DateTime month) {
    return service.budgets.map((budget) => {
      ...budget,
      'spent': service.spentForCategory(budget['category'] as String, month),
    }).toList();
  }

  List<Map<String, dynamic>> _goalsForMonth(DateTime month) {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);
    return service.goals.map((goal) {
      final contributions = List<Map<String, dynamic>>.from(
        (goal['contributions'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)),
      );
      final thisMonth = contributions.where((item) {
        final date = DateTime.parse(item['date'] as String);
        return !date.isBefore(start) && date.isBefore(end);
      }).fold<double>(0, (sum, item) => sum + (item['amount'] as num).toDouble());
      return {...goal, 'savedThisMonth': thisMonth};
    }).toList();
  }

  Map<String, dynamic> _currentReport() {
    final now = DateTime.now();
    final entries = Hive.box<LedgerEntry>('ledgerEntriesBox').values.where((e) =>
      e.date.year == now.year && e.date.month == now.month).map((e) => {
        'title': e.title, 'category': e.category, 'type': e.type,
        'amount': e.amount, 'date': e.date.toIso8601String(), 'note': e.note ?? '',
      }).toList();
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    final debts = Hive.box<Debt>('debtsBox').values.where((e) =>
      e.dateLent.isBefore(nextMonth)).map((e) => {
        'person': e.personName, 'type': e.type, 'amount': e.amount ?? 0,
        'item': e.itemName ?? '', 'settled': e.isSettled,
        'date': e.dateLent.toIso8601String(), 'note': e.notes ?? '',
      }).toList();
    return {
      'month': '${now.year}-${now.month.toString().padLeft(2, '0')} (current)',
      'transactions': entries,
      'legacyPeopleRecords': debts,
      'loans': _loansForMonth(now),
      'budgets': _budgetsForMonth(now),
      'goals': _goalsForMonth(now),
      'reminders': service.reminders.where((item) {
        final date = DateTime.parse(item['dueDate'] as String);
        return date.year == now.year && date.month == now.month;
      }).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      initialIndex: widget.initialTab.clamp(0, 7).toInt(),
      length: 8,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Your financial workspace'),
          bottom: const TabBar(
            isScrollable: true,
            labelColor: AppTheme.navy,
            indicatorColor: AppTheme.orange,
            tabs: [
              Tab(text: 'Budgets'), Tab(text: 'Savings'), Tab(text: 'People'),
              Tab(text: 'Reminders'), Tab(text: 'Insights'), Tab(text: 'Monthly records'), Tab(text: 'Backup'), Tab(text: 'Security'),
            ],
          ),
        ),
        body: TabBarView(children: [
          _budgets(), _goals(), _loans(), _reminders(), _insights(), _reports(), _backup(), _security(),
        ]),
      ),
    );
  }

  Widget _budgets() {
    final values = service.budgets;
    final now = DateTime.now();
    return ListView(padding: const EdgeInsets.all(18), children: [
      _intro('Spend with a plan', 'Set monthly limits and see how much of each budget you have used.'),
      const SizedBox(height: 14),
      ...values.map((item) {
        final limit = (item['limit'] as num).toDouble();
        final spent = service.spentForCategory(item['category'] as String, now);
        final progress = limit <= 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0);
        final over = spent > limit;
        return _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${item['name']}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.navy))),
            IconButton(onPressed: () async { await service.deleteBudget(item['id'] as String); refresh(); }, icon: const Icon(Icons.delete_outline)),
          ]),
          Text('${item['category']} · ${money(spent)} of ${money(limit)}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: progress, minHeight: 9, color: over ? Colors.red : AppTheme.orange, backgroundColor: AppTheme.cream)),
          const SizedBox(height: 6),
          Text(over ? 'Over budget by ${money(spent - limit)}' : '${money(limit - spent)} remaining', style: TextStyle(fontSize: 11, color: over ? Colors.red : AppTheme.muted, fontWeight: FontWeight.w700)),
        ]));
      }),
      if (values.isEmpty) _empty('No budgets yet', 'Create a category budget to keep spending under control.'),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _addBudget, icon: const Icon(Icons.add), label: const Text('Create a budget')),
    ]);
  }

  Widget _goals() {
    final values = service.goals;
    return ListView(padding: const EdgeInsets.all(18), children: [
      _intro('Make progress visible', 'Create savings goals and record contributions as you put money aside.'),
      const SizedBox(height: 14),
      ...values.map((item) {
        final target = (item['target'] as num).toDouble();
        final saved = (item['saved'] as num).toDouble();
        final progress = target <= 0 ? 0.0 : (saved / target).clamp(0.0, 1.0);
        return _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${item['name']}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.navy))),
            IconButton(onPressed: () async { await service.deleteGoal(item['id'] as String); refresh(); }, icon: const Icon(Icons.delete_outline)),
          ]),
          Text('${money(saved)} saved of ${money(target)}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: progress, minHeight: 9, color: const Color(0xFF4E9B72), backgroundColor: AppTheme.cream)),
          const SizedBox(height: 6),
          Text('${(progress * 100).toStringAsFixed(0)}% complete · ${money((target - saved).clamp(0, target))} to go', style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () async {
            final amount = await _amountDialog('Add savings', 'Contribution (KSh)');
            if (amount != null) { await service.contributeToGoal(item['id'] as String, amount); refresh(); }
          }, icon: const Icon(Icons.add), label: const Text('Add contribution')),
        ]));
      }),
      if (values.isEmpty) _empty('No savings goals yet', 'Choose something important and start saving towards it.'),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _addGoal, icon: const Icon(Icons.add), label: const Text('Create a savings goal')),
    ]);
  }

  Widget _loans() {
    final values = service.loans;
    final lent = values.where((e) => e['direction'] == 'lent').fold<double>(0, (s,e) => s + ((e['amount'] as num).toDouble() - (e['repaid'] as num).toDouble()));
    final borrowed = values.where((e) => e['direction'] == 'borrowed').fold<double>(0, (s,e) => s + ((e['amount'] as num).toDouble() - (e['repaid'] as num).toDouble()));
    return ListView(padding: const EdgeInsets.all(18), children: [
      _intro('Money between people', 'Track money you lend, money you borrow, and every repayment.'),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _stat('Still owed to you', lent, const Color(0xFF287A58))),
        const SizedBox(width: 9),
        Expanded(child: _stat('You still owe', borrowed, AppTheme.orange)),
      ]),
      const SizedBox(height: 12),
      ...values.map((loan) {
        final amount = (loan['amount'] as num).toDouble();
        final repaid = (loan['repaid'] as num).toDouble();
        final outstanding = (amount - repaid).clamp(0, amount).toDouble();
        final repayments = List<Map<String, dynamic>>.from((loan['repayments'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)));
        final dueValue = loan['dueDate'] as String?;
        final dueDate = dueValue == null ? null : DateTime.tryParse(dueValue);
        final today = DateTime.now();
        final isOverdue = outstanding > 0 && dueDate != null && DateTime(dueDate.year, dueDate.month, dueDate.day).isBefore(DateTime(today.year, today.month, today.day));
        final status = outstanding <= 0.009 ? 'Fully Paid' : isOverdue ? 'Overdue' : repaid > 0 ? 'Partially Paid' : 'Pending';
        final statusColor = status == 'Fully Paid' ? const Color(0xFF287A58) : status == 'Overdue' ? Colors.red : status == 'Partially Paid' ? AppTheme.orange : AppTheme.muted;
        return _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${loan['person']}', style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900))),
            Text(loan['direction'] == 'lent' ? 'YOU LENT' : 'YOU BORROWED', style: const TextStyle(color: AppTheme.muted, fontSize: 9, fontWeight: FontWeight.w900)),
            const SizedBox(width: 7),
            Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: statusColor.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)), child: Text(status, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w800))),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Remove this people record?'),
                    content: const Text('The record will be hidden from the active list but kept in any future monthly archive for the period it existed.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await service.deleteLoan(loan['id'] as String);
                  refresh();
                }
              },
              icon: const Icon(Icons.delete_outline, size: 18),
              tooltip: 'Remove record',
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            'Principal ${money(amount)} · Repaid ${money(repaid)}',
            style: const TextStyle(fontSize: 11, color: AppTheme.muted),
          ),
          const SizedBox(height: 3),
          Text(
            loan['dueDate'] == null
                ? 'No repayment due date'
                : 'Due ${(loan['dueDate'] as String).split('T').first}',
            style: const TextStyle(fontSize: 10, color: AppTheme.muted),
          ),
          const SizedBox(height: 4),
          Text('Outstanding: ${money(outstanding)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppTheme.navy)),
          if (repayments.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${repayments.length} repayment record(s)', style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
          ],
          if (outstanding > 0) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => _repay(loan), child: const Text('Record repayment'))),
          if (outstanding == 0) const Text('This record is settled. No balance remains.', style: TextStyle(color: Color(0xFF287A58), fontWeight: FontWeight.w800, fontSize: 11)),
        ]));
      }),
      if (values.isEmpty) _empty('No lending or borrowing yet', 'Add a record when you lend money or borrow from someone.'),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _addLoan, icon: const Icon(Icons.add), label: const Text('Add lending / borrowing record')),
    ]);
  }

  Widget _reminders() {
    final values = [...service.reminders]..sort((a,b) => DateTime.parse(a['dueDate'] as String).compareTo(DateTime.parse(b['dueDate'] as String)));
    final selected = values.where((item) {
      final date = DateTime.parse(item['dueDate'] as String);
      return date.year == selectedReminderDate.year &&
        date.month == selectedReminderDate.month &&
        date.day == selectedReminderDate.day;
    }).toList();
    return ListView(padding: const EdgeInsets.all(18), children: [
      _intro('Your money calendar', 'View payment dates and keep bills, repayments, and important financial tasks in one place.'),
      const SizedBox(height: 12),
      _panel(CalendarDatePicker(
        initialDate: selectedReminderDate,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
        onDateChanged: (date) => setState(() => selectedReminderDate = date),
      )),
      const SizedBox(height: 12),
      Text('Due on ${selectedReminderDate.day}/${selectedReminderDate.month}/${selectedReminderDate.year}', style: const TextStyle(color: AppTheme.navy, fontSize: 15, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      ...selected.map((item) => _panel(Row(children: [
        Checkbox(value: item['completed'] == true, onChanged: (value) async {
          await service.completeReminder(item['id'] as String, value ?? false); refresh();
        }),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${item['title']}', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w800, decoration: item['completed'] == true ? TextDecoration.lineThrough : null)),
          Text(item['amount'] == null ? 'No amount attached' : money(item['amount'] as num), style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
        ])),
        IconButton(onPressed: () async { await service.deleteReminder(item['id'] as String); refresh(); }, icon: const Icon(Icons.delete_outline)),
      ]))),
      if (selected.isEmpty) _empty('Nothing scheduled for this day', 'Choose another date or add a payment reminder.'),
      const SizedBox(height: 14),
      FilledButton.icon(onPressed: _addReminder, icon: const Icon(Icons.add_alert), label: const Text('Add a reminder')),
      const SizedBox(height: 18),
      const Text('Upcoming reminders', style: TextStyle(color: AppTheme.navy, fontSize: 15, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      ...values.where((item) => item['completed'] != true && !DateTime.parse(item['dueDate'] as String).isBefore(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day))).take(6).map((item) => _panel(ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text('${item['title']}', style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w800, fontSize: 12)),
        subtitle: Text((item['dueDate'] as String).split('T').first, style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
        trailing: item['amount'] == null ? null : Text(money(item['amount'] as num), style: const TextStyle(color: AppTheme.orange, fontWeight: FontWeight.w900, fontSize: 11)),
      ))),
    ]);
  }

  Widget _insights() {
    final now = DateTime.now();
    final entries = Hive.box<LedgerEntry>('ledgerEntriesBox').values.where((entry) =>
      entry.date.year == now.year && entry.date.month == now.month).toList();
    final income = entries.where((entry) => entry.type == 'income').fold<double>(0, (sum, entry) => sum + entry.amount);
    final expenses = entries.where((entry) => entry.type == 'expense').fold<double>(0, (sum, entry) => sum + entry.amount);
    final net = income - expenses;
    final savingsRate = income <= 0 ? 0.0 : (net / income).clamp(0.0, 1.0);
    final categoryTotals = <String, double>{};
    for (final entry in entries.where((entry) => entry.type == 'expense')) {
      categoryTotals[entry.category] = (categoryTotals[entry.category] ?? 0) + entry.amount;
    }
    final categories = categoryTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final largest = categories.isEmpty ? 1.0 : categories.first.value;
    final budgetAlerts = service.budgets.where((budget) =>
      service.spentForCategory(budget['category'] as String, now) > (budget['limit'] as num).toDouble()).toList();

    return ListView(padding: const EdgeInsets.all(18), children: [
      _intro('Your money, explained', 'A simple monthly health check based on the records you have entered.'),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: _stat('Income', income, const Color(0xFF287A58))),
        const SizedBox(width: 8),
        Expanded(child: _stat('Expenses', expenses, AppTheme.orange)),
      ]),
      const SizedBox(height: 10),
      _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('NET CASH FLOW', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 6),
        Text(money(net), style: TextStyle(color: net >= 0 ? const Color(0xFF287A58) : Colors.red, fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        Text(net >= 0 ? 'Your recorded income is higher than spending.' : 'Your recorded spending is higher than income.', style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
        const SizedBox(height: 14),
        Text('Savings rate: ${(savingsRate * 100).toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w800, fontSize: 12)),
        const SizedBox(height: 7),
        ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: savingsRate, minHeight: 9, color: const Color(0xFF4E9B72), backgroundColor: AppTheme.cream)),
        const SizedBox(height: 5),
        const Text('Calculated as (income minus expenses) divided by income. It is not a bank balance.', style: TextStyle(color: AppTheme.muted, fontSize: 10)),
      ])),
      const SizedBox(height: 12),
      _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('WHERE YOUR SPENDING GOES', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 12),
        if (categories.isEmpty) const Text('Add expenses to see category trends.', style: TextStyle(color: AppTheme.muted, fontSize: 11)),
        ...categories.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(item.key, style: const TextStyle(color: AppTheme.navy, fontSize: 12, fontWeight: FontWeight.w700))),
              Text(money(item.value), style: const TextStyle(color: AppTheme.navy, fontSize: 11, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 5),
            ClipRRect(borderRadius: BorderRadius.circular(7), child: LinearProgressIndicator(value: (item.value / largest).clamp(0.0, 1.0), minHeight: 7, color: AppTheme.orange, backgroundColor: AppTheme.cream)),
          ]),
        )),
      ])),
      const SizedBox(height: 12),
      _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('BUDGET CHECK', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 8),
        if (service.budgets.isEmpty) const Text('Create budgets to receive spending warnings here.', style: TextStyle(color: AppTheme.muted, fontSize: 11)),
        if (budgetAlerts.isNotEmpty) ...budgetAlerts.map((budget) {
          final spent = service.spentForCategory(budget['category'] as String, now);
          final limit = (budget['limit'] as num).toDouble();
          return Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text('${budget['name']}: over by ${money(spent - limit)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700, fontSize: 11)),
          );
        }),
        if (service.budgets.isNotEmpty && budgetAlerts.isEmpty) const Text('No budget has been exceeded this month.', style: TextStyle(color: Color(0xFF287A58), fontSize: 11, fontWeight: FontWeight.w700)),
      ])),
    ]);
  }

  Widget _reports() {
    final records = [...service.archives]..sort((a,b) => (b['month'] as String).compareTo(a['month'] as String));
    final current = _currentReport();
    return ListView(padding: const EdgeInsets.all(18), children: [
      _intro('Your financial history', 'Each completed month is kept as a separate record. Download a PDF whenever you need it.'),
      const SizedBox(height: 14),
      _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('CURRENT MONTH · LIVE REPORT', style: TextStyle(fontSize: 10, color: AppTheme.muted, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 6),
        Text(current['month'] as String, style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 17)),
        const SizedBox(height: 5),
        Text('${(current['transactions'] as List).length} transactions · not yet closed', style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: busy ? null : () => _download(current), icon: const Icon(Icons.download_rounded), label: const Text('Download current month PDF')),
      ])),
      const SizedBox(height: 8),
      if (records.isEmpty) _empty('No closed months yet', 'Your first monthly archive will be created automatically when a new month begins and you open the app.'),
      ...records.map((record) => _panel(Row(children: [
        const Icon(Icons.picture_as_pdf_outlined, color: AppTheme.orange, size: 28),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(record['month'] as String, style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900)),
          Text('${(record['transactions'] as List? ?? []).length} transactions · saved archive', style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
        ])),
        IconButton(onPressed: busy ? null : () => _download(record), icon: const Icon(Icons.download_rounded, color: AppTheme.navy), tooltip: 'Download PDF'),
      ]))),
      const SizedBox(height: 8),
      const Text('Monthly archives are stored on this device. Keep a backup of your phone data if you change or reset your device.', style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5)),
    ]);
  }

  Widget _security() => ListView(padding: const EdgeInsets.all(18), children: [
    _intro('Your records are protected', 'Quiet Ledger always requires your phone’s built-in authentication before showing financial information.'),
    const SizedBox(height: 14),
    _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [
        Icon(Icons.verified_user_rounded, color: Color(0xFF287A58), size: 28),
        SizedBox(width: 10),
        Expanded(child: Text('Mandatory device lock is active', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 13))),
      ]),
      const SizedBox(height: 10),
      const Text('Authenticate with fingerprint or your device PIN, pattern, or password every time you return to Quiet Ledger after leaving it. This protection cannot be switched off inside the app.', style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5)),
    ])),
    const SizedBox(height: 10),
    const Text('For best protection, keep a secure screen lock enabled on your phone. Exported backup files are separate from the app lock and should be stored privately.', style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5)),
  ]);

  Widget _backup() => ListView(padding: const EdgeInsets.all(18), children: [
    _intro('Protect your financial history', 'Create a full backup before changing phones or resetting this device. Restore a previous backup when needed.'),
    const SizedBox(height: 14),
    _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.cloud_upload_outlined, color: AppTheme.orange, size: 30),
      const SizedBox(height: 10),
      const Text('Create a backup', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 15)),
      const SizedBox(height: 5),
      const Text('Exports transactions, people records, budgets, savings goals, repayments, reminders, and monthly archives into one JSON backup file.', style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5)),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: () async {
          try {
            await BackupService.shareBackup();
          } catch (error) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Backup failed: $error')));
          }
        },
        icon: const Icon(Icons.download_rounded),
        label: const Text('Export full backup'),
      ),
    ])),
    const SizedBox(height: 10),
    _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.restore_rounded, color: AppTheme.navy, size: 30),
      const SizedBox(height: 10),
      const Text('Restore a backup', style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 15)),
      const SizedBox(height: 5),
      const Text('Restoring replaces the records currently on this phone with the records in the selected backup file. Export a backup of your current data first.', style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5)),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Replace this device’s records?'),
              content: const Text('This will replace the current ledger, people records, workspace data, and monthly archives with the selected backup. This cannot be undone unless you have another backup.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Continue')),
              ],
            ),
          );
          if (confirmed != true) return;
          try {
            final restored = await BackupService.restoreFromFile();
            if (!mounted) return;
            if (restored) {
              ref.invalidate(ledgerEntriesProvider);
              ref.invalidate(debtListProvider);
              refresh();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup restored successfully.')));
            }
          } catch (error) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Restore failed: $error')));
          }
        },
        icon: const Icon(Icons.folder_open_rounded),
        label: const Text('Choose backup file'),
      ),
    ])),
    const SizedBox(height: 8),
    const Text('Keep a copy somewhere separate from your phone, such as Google Drive or another secure storage location. The app does not upload backups automatically.', style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5)),
  ]);

  Widget _intro(String title, String subtitle) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(color: AppTheme.navy, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5)),
    const SizedBox(height: 5),
    Text(subtitle, style: const TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.4)),
  ]);

  Widget _panel(Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.line)),
    child: child,
  );

  Widget _stat(String label, double value, Color color) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: color.withValues(alpha: .09), borderRadius: BorderRadius.circular(16)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      Text(money(value), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15)),
    ]),
  );

  Widget _empty(String title, String subtitle) => _panel(Column(children: [
    const Icon(Icons.auto_awesome_outlined, color: AppTheme.orange, size: 28),
    const SizedBox(height: 8),
    Text(title, style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900)),
    const SizedBox(height: 4),
    Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.4)),
  ]));
}
