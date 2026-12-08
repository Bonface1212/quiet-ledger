import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../models/debt.dart';
import '../models/ledger_entry.dart';
import '../services/finance_workspace_service.dart';
import '../theme/app_theme.dart';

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
  }

  @override
  Widget build(BuildContext context) {
    final allItems = service.notifications;
    final items = filter == 'unread' ? allItems.where((item) => item['read'] != true).toList() : allItems;
    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: service.unreadNotificationCount == 0
                ? null
                : () async {
                    await service.markAllNotificationsRead();
                    if (mounted) setState(() {});
                  },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(children: [
              _filterChip('all', 'All', allItems.length),
              const SizedBox(width: 8),
              _filterChip('unread', 'Unread', service.unreadNotificationCount),
            ]),
          ),
          Expanded(child: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.notifications_none_rounded, size: 48, color: AppTheme.muted),
                    const SizedBox(height: 12),
                    const Text('You’re all caught up', style: TextStyle(color: AppTheme.navy, fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 5),
                    const Text('New lending, borrowing and repayment alerts will appear here.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final item = items[index];
                final read = item['read'] == true;
                final created = DateTime.tryParse(item['createdAt'] as String? ?? '');
                return Material(
                  color: read ? Colors.white : const Color(0xFFFFF0E4),
                  borderRadius: BorderRadius.circular(17),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(17),
                    onTap: () async {
                      await service.markNotificationRead(item['id'] as String);
                      if (mounted) setState(() {});
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            item['type'] == 'repayment'
                                ? Icons.payments_rounded
                                : Icons.handshake_rounded,
                            color: item['type'] == 'repayment' ? const Color(0xFF287A58) : AppTheme.orange,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['title'] as String? ?? 'Quiet Ledger alert', style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w900, fontSize: 13)),
                                const SizedBox(height: 4),
                                Text(item['body'] as String? ?? '', style: const TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.4)),
                                if (created != null) ...[
                                  const SizedBox(height: 6),
                                  Text(MaterialLocalizations.of(context).formatMediumDate(created), style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
                                ],
                              ],
                            ),
                          ),
                          if (!read) const Icon(Icons.circle, color: AppTheme.orange, size: 9),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String value, String label, int count) {
    final selected = filter == value;
    return ChoiceChip(
      selected: selected,
      label: Text('$label ($count)'),
      onSelected: (_) => setState(() => filter = value),
      selectedColor: AppTheme.orange.withValues(alpha: .18),
      labelStyle: TextStyle(color: selected ? AppTheme.orange : AppTheme.navy, fontWeight: FontWeight.w800, fontSize: 12),
      side: BorderSide(color: selected ? AppTheme.orange : AppTheme.line),
      backgroundColor: Colors.white,
    );
  }
}
