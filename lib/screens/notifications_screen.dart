import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../models/debt.dart';
import '../models/ledger_entry.dart';
import '../services/finance_workspace_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final FinanceWorkspaceService service;
  String filter = 'all';

  @override
  void initState() {
    super.initState();
    service = FinanceWorkspaceService(
      box: Hive.box<dynamic>(FinanceWorkspaceService.boxName),
      entries: Hive.box<LedgerEntry>('ledgerEntriesBox'),
      debts: Hive.box<Debt>('debtsBox'),
    );
    service.createOverdueNotifications().then((_) {
      if (mounted) setState(() {});
    });
  }

  IconData _icon(String type) {
    switch (type) {
      case 'overdue': return Icons.error_outline_rounded;
      case 'repayment': return Icons.payments_rounded;
      case 'reminder': return Icons.event_available_rounded;
      case 'transaction': return Icons.swap_horiz_rounded;
      case 'budget': return Icons.account_balance_wallet_outlined;
      case 'goal': return Icons.savings_outlined;
      case 'loan': return Icons.handshake_outlined;
      default: return Icons.notifications_none_rounded;
    }
  }

  Color _accent(String type, BuildContext context) {
    switch (type) {
      case 'overdue': return Theme.of(context).colorScheme.error;
      case 'repayment': return const Color(0xFF4E9B72);
      case 'reminder': return const Color(0xFFE19A35);
      case 'budget': return Theme.of(context).colorScheme.secondary;
      case 'goal': return const Color(0xFF4E9B72);
      default: return Theme.of(context).colorScheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = service.notifications;
    final items = filter == 'unread' ? all.where((item) => item['read'] != true).toList() : all;
    final now = DateTime.now();
    final today = items.where((item) {
      final date = DateTime.tryParse(item['createdAt'] as String? ?? '');
      return date != null && date.year == now.year && date.month == now.month && date.day == now.day;
    }).toList();
    final earlier = items.where((item) {
      final date = DateTime.tryParse(item['createdAt'] as String? ?? '');
      return date == null || date.year != now.year || date.month != now.month || date.day != now.day;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: service.unreadNotificationCount == 0 ? null : () async {
              await service.markAllNotificationsRead();
              if (mounted) setState(() {});
            },
            child: const Text('Mark all read'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: Row(children: [
            _filterChip('all', 'All', all.length),
            const SizedBox(width: 8),
            _filterChip('unread', 'Unread', service.unreadNotificationCount),
          ]),
        ),
        Expanded(child: items.isEmpty
          ? Center(child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.notifications_none_rounded, size: 48, color: theme.colorScheme.onSurface.withValues(alpha: .45)),
                const SizedBox(height: 12),
                Text('You’re all caught up', style: theme.textTheme.titleLarge),
                const SizedBox(height: 5),
                Text('New records, repayments, reminders and updates will appear here.', textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
              ]),
            ))
          : ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 28), children: [
              if (today.isNotEmpty) ...[
                Text('Today', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                ...today.map(_notificationCard),
                const SizedBox(height: 18),
              ],
              if (earlier.isNotEmpty) ...[
                Text('Earlier', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                ...earlier.map(_notificationCard),
              ],
            ]),
        ),
      ]),
    );
  }

  Widget _notificationCard(Map<String, dynamic> item) {
    final theme = Theme.of(context);
    final read = item['read'] == true;
    final type = item['type'] as String? ?? '';
    final created = DateTime.tryParse(item['createdAt'] as String? ?? '');
    final accent = _accent(type, context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor.withValues(alpha: .35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          if (!read) await service.markNotificationRead(item['id'] as String);
          if (mounted) setState(() {});
        },
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(color: accent.withValues(alpha: .13), shape: BoxShape.circle),
              child: Icon(_icon(type), color: accent, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item['title'] as String? ?? 'Quiet Ledger update', style: theme.textTheme.titleMedium?.copyWith(fontSize: 13)),
              const SizedBox(height: 4),
              Text(item['body'] as String? ?? '', style: theme.textTheme.bodySmall?.copyWith(height: 1.45)),
              if (created != null) ...[
                const SizedBox(height: 7),
                Text(_timeLabel(created), style: theme.textTheme.bodySmall?.copyWith(fontSize: 10)),
              ],
            ])),
            if (!read) Padding(
              padding: const EdgeInsets.only(left: 8, top: 5),
              child: Container(width: 8, height: 8, decoration: BoxDecoration(color: theme.colorScheme.secondary, shape: BoxShape.circle)),
            ),
          ]),
        ),
      ),
    );
  }

  String _timeLabel(DateTime date) {
    final difference = DateTime.now().difference(date);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes} min ago';
    if (difference.inDays < 1) return '${difference.inHours} hr ago';
    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  Widget _filterChip(String value, String label, int count) {
    final selected = filter == value;
    final theme = Theme.of(context);
    return ChoiceChip(
      selected: selected,
      label: Text('$label ($count)'),
      onSelected: (_) => setState(() => filter = value),
      selectedColor: theme.colorScheme.secondary.withValues(alpha: .16),
      labelStyle: TextStyle(color: selected ? theme.colorScheme.secondary : theme.colorScheme.onSurface, fontWeight: FontWeight.w800, fontSize: 12),
      side: BorderSide(color: selected ? theme.colorScheme.secondary : theme.dividerColor),
      backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
    );
  }
}
