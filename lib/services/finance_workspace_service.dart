import 'package:hive/hive.dart';
import '../models/debt.dart';
import '../models/ledger_entry.dart';
import 'notification_service.dart';

/// Stores the extended finance workspace as Hive maps so existing user data
/// and the original Hive adapters remain backward compatible.
class FinanceWorkspaceService {
  static const boxName = 'financeWorkspaceBox';
  final Box<dynamic> box;
  final Box<LedgerEntry> entries;
  final Box<Debt> debts;

  FinanceWorkspaceService({
    required this.box,
    required this.entries,
    required this.debts,
  });

  List<Map<String, dynamic>> _list(String key) {
    final raw = box.get(key, defaultValue: <dynamic>[]) as List;
    return raw.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> _save(String key, List<Map<String, dynamic>> values) =>
      box.put(key, values);

  List<Map<String, dynamic>> get budgets => _list('budgets').where((item) => item['active'] != false).toList();
  List<Map<String, dynamic>> get goals => _list('goals').where((item) => item['active'] != false).toList();
  List<Map<String, dynamic>> get loans => _list('loans').where((item) => item['active'] != false).toList();
  List<Map<String, dynamic>> get reminders => _list('reminders').where((item) => item['active'] != false).toList();
  List<Map<String, dynamic>> get archives => _list('monthlyArchives');
  List<Map<String, dynamic>> get notifications {
    final items = _list('notifications');
    items.sort((a, b) => (b['createdAt'] as String).compareTo(a['createdAt'] as String));
    return items;
  }

  int get unreadNotificationCount =>
      notifications.where((item) => item['read'] != true).length;

  Future<void> addActivityNotification({
    required String title,
    required String body,
    String type = 'activity',
  }) async {
    final id = _id();
    final values = _list('notifications');
    values.add({
      'id': id,
      'title': title,
      'body': body,
      'type': type,
      'createdAt': DateTime.now().toIso8601String(),
      'read': false,
    });
    await _save('notifications', values);
    await NotificationService.showInstant(id: id, title: title, body: body);
  }

  Future<void> createOverdueNotifications() async {
    final values = _list('notifications');
    final existing = values.map((item) => item['referenceId']).whereType<String>().toSet();
    final today = DateTime.now();
    for (final loan in loans) {
      final dueValue = loan['dueDate'] as String?;
      if (dueValue == null) continue;
      final due = DateTime.parse(dueValue);
      final amount = (loan['amount'] as num).toDouble();
      final repaid = (loan['repaid'] as num).toDouble();
      final outstanding = (amount - repaid).clamp(0, amount).toDouble();
      final key = 'overdue-${loan['id']}';
      if (!due.isBefore(DateTime(today.year, today.month, today.day)) || outstanding <= 0 || existing.contains(key)) continue;
      final title = 'Payment overdue';
      final body = '${loan['person']} has an outstanding balance of KSh ${outstanding.toStringAsFixed(2)}. Due date: ${due.toLocal().toString().split(' ').first}.';
      values.add({'id': _id(), 'title': title, 'body': body, 'type': 'overdue', 'createdAt': DateTime.now().toIso8601String(), 'read': false, 'referenceId': key});
      await NotificationService.showInstant(id: _id(), title: title, body: body);
      existing.add(key);
    }
    await _save('notifications', values);
  }

  Future<void> markNotificationRead(String id) async {
    final values = _list('notifications');
    final index = values.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    values[index]['read'] = true;
    await _save('notifications', values);
  }

  Future<void> markAllNotificationsRead() async {
    final values = _list('notifications');
    for (final item in values) {
      item['read'] = true;
    }
    await _save('notifications', values);
  }


  String _id() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> addBudget({
    required String name,
    required String category,
    required double limit,
  }) async {
    final values = _list('budgets');
    values.add({
      'id': _id(), 'name': name, 'category': category, 'limit': limit,
      'createdAt': DateTime.now().toIso8601String(), 'active': true,
    });
    await _save('budgets', values);
    await addActivityNotification(title: 'Budget created', body: '$name budget set for KSh ${limit.toStringAsFixed(2)} in $category.', type: 'budget');
  }

  Future<void> deleteBudget(String id) async {
    final values = _list('budgets');
    final index = values.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    values[index]['active'] = false;
    values[index]['deletedAt'] = DateTime.now().toIso8601String();
    await _save('budgets', values);
  }

  Future<void> addGoal({
    required String name,
    required double target,
    required double initialSaved,
    DateTime? deadline,
  }) async {
    final values = _list('goals');
    values.add({
      'id': _id(), 'name': name, 'target': target, 'saved': initialSaved,
      'deadline': deadline?.toIso8601String(),
      'createdAt': DateTime.now().toIso8601String(),
      'initialSaved': initialSaved,
      'contributions': <Map<String, dynamic>>[],
      'active': true,
    });
    await _save('goals', values);
    await addActivityNotification(title: 'Savings goal created', body: '$name goal created with a target of KSh ${target.toStringAsFixed(2)}.', type: 'goal');
  }

  Future<void> contributeToGoal(String id, double amount) async {
    final values = goals;
    final index = values.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    values[index]['saved'] = (values[index]['saved'] as num).toDouble() + amount;
    final contributions = List<Map<String, dynamic>>.from(
      (values[index]['contributions'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)),
    );
    contributions.add({'amount': amount, 'date': DateTime.now().toIso8601String()});
    values[index]['contributions'] = contributions;
    await _save('goals', values);
    await addActivityNotification(title: 'Savings contribution added', body: 'KSh ${amount.toStringAsFixed(2)} added to ${values[index]['name']}.', type: 'goal');
  }

  Future<void> deleteGoal(String id) async {
    final values = _list('goals');
    final index = values.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    values[index]['active'] = false;
    values[index]['deletedAt'] = DateTime.now().toIso8601String();
    await _save('goals', values);
  }

  Future<void> addLoan({
    required String person,
    required String direction,
    required double amount,
    String? phone,
    DateTime? dueDate,
    String? note,
  }) async {
    final values = _list('loans');
    values.add({
      'id': _id(), 'person': person, 'phone': phone ?? '', 'direction': direction,
      'amount': amount, 'repaid': 0.0,
      'createdAt': DateTime.now().toIso8601String(),
      'dueDate': dueDate?.toIso8601String(), 'note': note ?? '',
      'repayments': <Map<String, dynamic>>[], 'active': true,
    });
    await _save('loans', values);
    final directionLabel = direction == 'lent' ? 'Money lent' : 'Money borrowed';
    await addActivityNotification(
      title: directionLabel,
      body: 'KSh ${amount.toStringAsFixed(2)} recorded for $person.',
      type: 'loan',
    );
    if (dueDate != null) {
      await NotificationService.scheduleReminder(
        id: values.last['id'] as String,
        title: 'Repayment due: $person',
        dueDate: dueDate,
        note: 'A KSh ${amount.toStringAsFixed(2)} repayment is due. Check your Quiet Ledger records.',
      );
    }
  }

  Future<void> recordRepayment(String id, double amount, {String? note}) async {
    final values = loans;
    final index = values.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    final loan = values[index];
    final principal = (loan['amount'] as num).toDouble();
    final repaid = (loan['repaid'] as num).toDouble();
    final outstanding = (principal - repaid).clamp(0, principal).toDouble();
    if (amount <= 0 || amount > outstanding) {
      throw ArgumentError('Repayment must be greater than zero and no more than the outstanding balance.');
    }
    final repayments = List<Map<String, dynamic>>.from(
      (loan['repayments'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)),
    );
    repayments.add({
      'amount': amount, 'date': DateTime.now().toIso8601String(),
      'note': note ?? '',
    });
    loan['repayments'] = repayments;
    loan['repaid'] = repaid + amount;
    await _save('loans', values);
    final remaining = (principal - repaid - amount).clamp(0, principal).toDouble();
    final fullyRepaid = remaining <= 0.009;
    await addActivityNotification(
      title: fullyRepaid ? 'Record settled' : 'Repayment received',
      body: fullyRepaid ? 'The full KSh ${principal.toStringAsFixed(2)} for ${loan['person']} has been repaid. Remaining balance: KSh 0.00. Status: Fully Paid.' : 'KSh ${amount.toStringAsFixed(2)} received from ${loan['person']}. KSh ${remaining.toStringAsFixed(2)} remaining. Status: Partially Paid.',
      type: 'repayment',
    );
  }

  Future<void> deleteLoan(String id) async {
    final values = _list('loans');
    final index = values.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    values[index]['active'] = false;
    values[index]['deletedAt'] = DateTime.now().toIso8601String();
    await _save('loans', values);
  }

  Future<void> addReminder({
    required String title,
    required DateTime dueDate,
    double? amount,
    String? note,
  }) async {
    final values = _list('reminders');
    final id = _id();
    values.add({
      'id': id, 'title': title, 'dueDate': dueDate.toIso8601String(),
      'amount': amount, 'note': note ?? '', 'completed': false, 'active': true,
    });
    await _save('reminders', values);
    await addActivityNotification(title: 'Reminder created', body: '$title scheduled for ${dueDate.toLocal().toString().split(' ').first}.', type: 'reminder');
    await NotificationService.scheduleReminder(
      id: id, title: title, dueDate: dueDate, note: note,
    );
  }

  Future<void> completeReminder(String id, bool completed) async {
    final values = _list('reminders');
    final index = values.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    values[index]['completed'] = completed;
    await _save('reminders', values);
    final reminder = values[index];
    final reminderId = reminder['id'] as String;
    if (completed) {
      await NotificationService.cancelReminder(reminderId);
    } else {
      await NotificationService.scheduleReminder(
        id: reminderId,
        title: reminder['title'] as String,
        dueDate: DateTime.parse(reminder['dueDate'] as String),
        note: reminder['note'] as String?,
      );
    }
  }

  Future<void> deleteReminder(String id) async {
    final values = _list('reminders');
    final index = values.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    values[index]['active'] = false;
    values[index]['deletedAt'] = DateTime.now().toIso8601String();
    await _save('reminders', values);
    await NotificationService.cancelReminder(id);
  }

  double spentForCategory(String category, DateTime month) {
    return entries.values.where((entry) =>
      entry.type == 'expense' &&
      entry.category == category &&
      entry.date.year == month.year &&
      entry.date.month == month.month
    ).fold<double>(0, (sum, entry) => sum + entry.amount);
  }

  /// Archives every completed month since the first known record.
  /// Original entries are deliberately never deleted: the archive is a
  /// frozen copy and the active month is selected by date.
  Future<void> archiveCompletedMonths({DateTime? now}) async {
    final today = now ?? DateTime.now();
    final lastCompleted = DateTime(today.year, today.month, 1);
    final dates = <DateTime>[
      ...entries.values.map((entry) => DateTime(entry.date.year, entry.date.month)),
      ...debts.values.map((debt) => DateTime(debt.dateLent.year, debt.dateLent.month)),
      ..._list('loans').map((item) {
        final date = DateTime.parse(item['createdAt'] as String);
        return DateTime(date.year, date.month);
      }),
      ..._list('reminders').map((item) {
        final date = DateTime.parse(item['dueDate'] as String);
        return DateTime(date.year, date.month);
      }),
      ..._list('budgets').map((item) {
        final date = DateTime.parse(item['createdAt'] as String);
        return DateTime(date.year, date.month);
      }),
      ..._list('goals').map((item) {
        final date = DateTime.parse(item['createdAt'] as String);
        return DateTime(date.year, date.month);
      }),
    ];
    if (dates.isEmpty) return;
    dates.sort((a, b) => a.compareTo(b));
    var cursor = dates.first;
    final existing = archives;
    final archivedKeys = existing.map((item) => item['month'] as String).toSet();

    while (cursor.isBefore(lastCompleted)) {
      final key = '${cursor.year}-${cursor.month.toString().padLeft(2, '0')}';
      if (!archivedKeys.contains(key)) {
        final monthEnd = DateTime(cursor.year, cursor.month + 1, 1);
        final monthEntries = entries.values.where((entry) =>
          entry.date.year == cursor.year && entry.date.month == cursor.month
        ).map((entry) => {
          'title': entry.title, 'category': entry.category, 'type': entry.type,
          'amount': entry.amount, 'date': entry.date.toIso8601String(),
          'note': entry.note ?? '',
        }).toList();

        final monthDebts = debts.values.where((debt) =>
          debt.dateLent.isBefore(monthEnd)
        ).map((debt) => {
          'person': debt.personName, 'type': debt.type, 'amount': debt.amount ?? 0,
          'item': debt.itemName ?? '', 'settled': debt.isSettled,
          'date': debt.dateLent.toIso8601String(), 'note': debt.notes ?? '',
        }).toList();

        final monthLoans = <Map<String, dynamic>>[];
        for (final loan in _list('loans')) {
          final created = DateTime.parse(loan['createdAt'] as String);
          final deletedAt = loan['deletedAt'] as String?;
          final deleted = deletedAt == null ? null : DateTime.parse(deletedAt);
          final existedThisMonth = created.isBefore(monthEnd) &&
            (deleted == null || !deleted.isBefore(cursor));
          if (!existedThisMonth) continue;
          final allRepayments = List<Map<String, dynamic>>.from(
            (loan['repayments'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)),
          );
          final repaymentsToDate = allRepayments.where((repayment) =>
            DateTime.parse(repayment['date'] as String).isBefore(monthEnd)
          ).toList();
          final repaymentEvents = repaymentsToDate.where((repayment) {
            final date = DateTime.parse(repayment['date'] as String);
            return date.year == cursor.year && date.month == cursor.month;
          }).toList();
          final monthRepaid = repaymentEvents.fold<double>(
            0, (sum, repayment) => sum + ((repayment['amount'] as num).toDouble()),
          );
          final repaidToDate = repaymentsToDate.fold<double>(
            0, (sum, repayment) => sum + ((repayment['amount'] as num).toDouble()),
          );
          final principal = (loan['amount'] as num).toDouble();
          monthLoans.add({
            'person': loan['person'], 'direction': loan['direction'],
            'amount': principal, 'repaid': monthRepaid,
            'outstanding': (principal - repaidToDate).clamp(0, principal),
            'createdAt': loan['createdAt'], 'dueDate': loan['dueDate'], 'repayments': repaymentEvents,
            'note': loan['note'] ?? '',
          });
        }

        final monthBudgets = _list('budgets').where((item) {
          final created = DateTime.parse(item['createdAt'] as String);
          final deletedAt = item['deletedAt'] as String?;
          return created.isBefore(monthEnd) &&
            (deletedAt == null || !DateTime.parse(deletedAt).isBefore(cursor));
        }).map((item) => {
          ...item,
          'spent': spentForCategory(item['category'] as String, cursor),
        }).toList();
        final monthGoals = _list('goals').where((item) {
          final created = DateTime.parse(item['createdAt'] as String);
          final deletedAt = item['deletedAt'] as String?;
          return created.isBefore(monthEnd) &&
            (deletedAt == null || !DateTime.parse(deletedAt).isBefore(cursor));
        }).map((item) {
          final allContributions = List<Map<String, dynamic>>.from(
            (item['contributions'] as List? ?? []).map((value) => Map<String, dynamic>.from(value as Map)),
          );
          final contributionsToDate = allContributions.where((value) =>
            DateTime.parse(value['date'] as String).isBefore(monthEnd)
          ).toList();
          final contributionsThisMonth = contributionsToDate.where((value) {
            final date = DateTime.parse(value['date'] as String);
            return date.year == cursor.year && date.month == cursor.month;
          }).toList();
          final initial = (item['initialSaved'] as num? ?? 0).toDouble();
          final saved = initial + contributionsToDate.fold<double>(
            0, (sum, value) => sum + (value['amount'] as num).toDouble(),
          );
          final savedThisMonth = contributionsThisMonth.fold<double>(
            0, (sum, value) => sum + (value['amount'] as num).toDouble(),
          );
          return {...item, 'saved': saved, 'savedThisMonth': savedThisMonth, 'contributions': contributionsThisMonth};
        }).toList();

        existing.add({
          'month': key,
          'closedAt': DateTime.now().toIso8601String(),
          'transactions': monthEntries,
          'legacyPeopleRecords': monthDebts,
          'loans': monthLoans,
          'budgets': monthBudgets,
          'goals': monthGoals,
          'reminders': _list('reminders').where((item) {
            final date = DateTime.parse(item['dueDate'] as String);
            return date.year == cursor.year && date.month == cursor.month;
          }).toList(),
        });
        archivedKeys.add(key);
      }
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    await _save('monthlyArchives', existing);
  }

  Map<String, dynamic>? archiveFor(String month) {
    for (final archive in archives) {
      if (archive['month'] == month) return archive;
    }
    return null;
  }
}
