import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/debt.dart';
import '../models/ledger_entry.dart';
import 'finance_workspace_service.dart';
import 'notification_service.dart';

class BackupService {
  static Future<File> createBackupFile() async {
    final entries = Hive.box<LedgerEntry>('ledgerEntriesBox');
    final debts = Hive.box<Debt>('debtsBox');
    final workspace = Hive.box<dynamic>(FinanceWorkspaceService.boxName);

    final payload = <String, dynamic>{
      'format': 'quiet-ledger-backup',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'transactions': entries.values.map((entry) => {
        'title': entry.title,
        'category': entry.category,
        'type': entry.type,
        'amount': entry.amount,
        'date': entry.date.toIso8601String(),
        'note': entry.note,
      }).toList(),
      'peopleRecords': debts.values.map((debt) => {
        'personName': debt.personName,
        'type': debt.type,
        'amount': debt.amount,
        'itemName': debt.itemName,
        'dateLent': debt.dateLent.toIso8601String(),
        'isSettled': debt.isSettled,
        'lastReminderDate': debt.lastReminderDate?.toIso8601String(),
        'notes': debt.notes,
      }).toList(),
      'workspace': workspace.toMap().map(
        (key, value) => MapEntry(key.toString(), value),
      ),
    };

    final directory = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final file = File('${directory.path}/quiet-ledger-backup-$stamp.json');
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
      flush: true,
    );
    return file;
  }

  static Future<void> shareBackup() async {
    final file = await createBackupFile();
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: 'Quiet Ledger backup',
      text: 'Your Quiet Ledger financial records backup.',
    );
  }

  static Future<bool> restoreFromFile() async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: false,
    );
    if (selection == null || selection.files.isEmpty) return false;
    final path = selection.files.single.path;
    if (path == null) throw const FormatException('The selected backup file could not be opened.');

    final decoded = jsonDecode(await File(path).readAsString());
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != 'quiet-ledger-backup' ||
        decoded['version'] != 1) {
      throw const FormatException('This is not a supported Quiet Ledger backup file.');
    }

    // Validate and construct every record before clearing existing data.
    final transactionData = (decoded['transactions'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final peopleData = (decoded['peopleRecords'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final workspaceData = Map<String, dynamic>.from(decoded['workspace'] as Map);

    final restoredEntries = transactionData.map((item) => LedgerEntry(
      title: item['title'] as String,
      category: item['category'] as String,
      type: item['type'] as String,
      amount: (item['amount'] as num).toDouble(),
      date: DateTime.parse(item['date'] as String),
      note: item['note'] as String?,
    )).toList();

    final restoredDebts = peopleData.map((item) => Debt(
      personName: item['personName'] as String,
      type: item['type'] as String,
      amount: (item['amount'] as num?)?.toDouble(),
      itemName: item['itemName'] as String?,
      dateLent: DateTime.parse(item['dateLent'] as String),
      isSettled: item['isSettled'] as bool? ?? false,
      lastReminderDate: item['lastReminderDate'] == null
          ? null
          : DateTime.parse(item['lastReminderDate'] as String),
      notes: item['notes'] as String?,
    )).toList();

    final entries = Hive.box<LedgerEntry>('ledgerEntriesBox');
    final debts = Hive.box<Debt>('debtsBox');
    final workspace = Hive.box<dynamic>(FinanceWorkspaceService.boxName);

    await NotificationService.cancelAll();
    await entries.clear();
    await debts.clear();
    await workspace.clear();

    for (final entry in restoredEntries) {
      await entries.add(entry);
    }
    for (final debt in restoredDebts) {
      await debts.add(debt);
    }
    await workspace.putAll(workspaceData);

    final reminderData = (workspaceData['reminders'] as List? ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map));
    for (final reminder in reminderData) {
      if (reminder['active'] == false || reminder['completed'] == true) continue;
      await NotificationService.scheduleReminder(
        id: reminder['id'] as String,
        title: reminder['title'] as String,
        dueDate: DateTime.parse(reminder['dueDate'] as String),
        note: reminder['note'] as String?,
      );
    }

    final service = FinanceWorkspaceService(
      box: workspace,
      entries: entries,
      debts: debts,
    );
    await service.archiveCompletedMonths();
    return true;
  }
}
