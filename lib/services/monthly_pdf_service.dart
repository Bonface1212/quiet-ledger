import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class MonthlyPdfService {
  static String _money(Object? value) =>
      'KSh ${((value as num?) ?? 0).toStringAsFixed(2)}';

  static Future<Uint8List> build(Map<String, dynamic> archive) async {
    final document = pw.Document();
    final month = archive['month'] as String? ?? 'Monthly report';
    final transactions = List<Map<String, dynamic>>.from(
      (archive['transactions'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
    );
    final people = List<Map<String, dynamic>>.from(
      (archive['legacyPeopleRecords'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
    );
    final loans = List<Map<String, dynamic>>.from(
      (archive['loans'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
    );
    final budgets = List<Map<String, dynamic>>.from(
      (archive['budgets'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
    );
    final goals = List<Map<String, dynamic>>.from(
      (archive['goals'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
    );
    final reminders = List<Map<String, dynamic>>.from(
      (archive['reminders'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
    );
    final repaymentRecords = <Map<String, dynamic>>[];
    for (final loan in loans) {
      final events = (loan['repayments'] as List? ?? [])
          .map((event) => Map<String, dynamic>.from(event as Map));
      for (final event in events) {
        repaymentRecords.add({...event, 'person': loan['person'], 'direction': loan['direction']});
      }
    }
    final totalRepaidThisMonth = repaymentRecords.fold<double>(
      0, (sum, event) => sum + ((event['amount'] as num?)?.toDouble() ?? 0),
    );

    final income = transactions.where((e) => e['type'] == 'income')
        .fold<double>(0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0));
    final expenses = transactions.where((e) => e['type'] == 'expense')
        .fold<double>(0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0));
    final lent = loans.where((e) => e['direction'] == 'lent')
        .fold<double>(0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0));
    final borrowed = loans.where((e) => e['direction'] == 'borrowed')
        .fold<double>(0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0));
    final lentOutstanding = loans.where((e) => e['direction'] == 'lent')
        .fold<double>(0, (sum, e) => sum + ((e['outstanding'] as num?)?.toDouble() ?? 0));
    final borrowedOutstanding = loans.where((e) => e['direction'] == 'borrowed')
        .fold<double>(0, (sum, e) => sum + ((e['outstanding'] as num?)?.toDouble() ?? 0));

    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(34),
      build: (context) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(20),
          decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF1C2B5A)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('QUIET LEDGER', style: pw.TextStyle(color: PdfColors.white, fontSize: 12, fontWeight: pw.FontWeight.bold, letterSpacing: 2)),
            pw.SizedBox(height: 9),
            pw.Text('Monthly financial record', style: pw.TextStyle(color: PdfColors.white, fontSize: 23, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 5),
            pw.Text(month, style: const pw.TextStyle(color: PdfColors.white, fontSize: 12)),
          ]),
        ),
        pw.SizedBox(height: 18),
        pw.Text('MONTHLY SUMMARY', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFF85899A), letterSpacing: 1.2)),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFECE5DB)),
          children: [
            _summaryRow('Income', _money(income)),
            _summaryRow('Expenses', _money(expenses)),
            _summaryRow('Net cash flow', _money(income - expenses)),
            _summaryRow('Total lending principal', _money(lent)),
            _summaryRow('Total borrowing principal', _money(borrowed)),
            _summaryRow('Still owed to you', _money(lentOutstanding)),
            _summaryRow('You still owe', _money(borrowedOutstanding)),
            _summaryRow('Repayments recorded this month', _money(totalRepaidThisMonth)),
            _summaryRow('Transactions recorded', transactions.length.toString()),
          ],
        ),
        pw.SizedBox(height: 18),
        _section('INCOME & EXPENSES'),
        if (transactions.isEmpty) pw.Text('No transactions recorded for this month.')
        else pw.Table(
          border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFECE5DB)),
          columnWidths: {0: const pw.FlexColumnWidth(1), 1: const pw.FlexColumnWidth(2.2), 2: const pw.FlexColumnWidth(1.2), 3: const pw.FlexColumnWidth(1), 4: const pw.FlexColumnWidth(1.2)},
          children: [
            _headerRow(['Date', 'Description', 'Category', 'Type', 'Amount']),
            ...transactions.map((e) => _dataRow([
              '${e['date'] ?? ''}'.split('T').first, '${e['title'] ?? ''}', '${e['category'] ?? ''}', '${e['type'] ?? ''}', _money(e['amount']),
            ])),
          ],
        ),
        pw.SizedBox(height: 18),
        _section('LENDING & BORROWING'),
        if (loans.isEmpty && people.isEmpty) pw.Text('No lending or borrowing records for this month.')
        else ...[
          if (loans.isNotEmpty) pw.Table(
            border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFECE5DB)),
            children: [
              _headerRow(['Person', 'Direction', 'Started', 'Due', 'Principal', 'Paid this month', 'Outstanding']),
              ...loans.map((e) => _dataRow([
                '${e['person'] ?? ''}', '${e['direction'] ?? ''}', '${e['createdAt'] ?? ''}'.split('T').first,
                e['dueDate'] == null ? '-' : '${e['dueDate']}'.split('T').first,
                _money(e['amount']), _money(e['repaid']), _money(e['outstanding']),
              ])),
            ],
          ),
          if (people.isNotEmpty) ...[
            pw.SizedBox(height: 7),
            pw.Text('Earlier people records', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
            pw.Table(
              border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFECE5DB)),
              children: [
                _headerRow(['Person', 'Date', 'Record', 'Amount / item', 'Status']),
                ...people.map((e) => _dataRow([
                  '${e['person'] ?? ''}', '${e['date'] ?? ''}'.split('T').first, '${e['type'] ?? ''}',
                  e['type'] == 'money' ? _money(e['amount']) : '${e['item'] ?? ''}',
                  e['settled'] == true ? 'Settled' : 'Open',
                ])),
              ],
            ),
          ],
        ],
        if (repaymentRecords.isNotEmpty) ...[
          pw.SizedBox(height: 14),
          _section('REPAYMENT DETAILS'),
          pw.Table(
            border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFECE5DB)),
            children: [
              _headerRow(['Date', 'Person', 'Direction', 'Amount', 'Note']),
              ...repaymentRecords.map((event) => _dataRow([
                '${event['date'] ?? ''}'.split('T').first,
                '${event['person'] ?? ''}',
                '${event['direction'] ?? ''}',
                _money(event['amount']),
                '${event['note'] ?? ''}',
              ])),
            ],
          ),
        ],
        pw.SizedBox(height: 18),
        _section('BUDGETS'),
        if (budgets.isEmpty) pw.Text('No budget records saved.')
        else pw.Table(
          border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFECE5DB)),
          children: [
            _headerRow(['Budget', 'Category', 'Limit', 'Spent', 'Remaining']),
            ...budgets.map((e) => _dataRow([
              '${e['name'] ?? ''}', '${e['category'] ?? ''}', _money(e['limit']), _money(e['spent']), _money((((e['limit'] as num?) ?? 0) - ((e['spent'] as num?) ?? 0)).clamp(0, (e['limit'] as num?) ?? 0)),
            ])),
          ],
        ),
        pw.SizedBox(height: 18),
        _section('SAVINGS GOALS'),
        if (goals.isEmpty) pw.Text('No savings goals saved.')
        else pw.Table(
          border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFECE5DB)),
          children: [
            _headerRow(['Goal', 'Target', 'Added this month', 'Total saved', 'Remaining']),
            ...goals.map((e) {
              final target = (e['target'] as num?)?.toDouble() ?? 0;
              final saved = (e['saved'] as num?)?.toDouble() ?? 0;
              return _dataRow([
                '${e['name'] ?? ''}', _money(target), _money(e['savedThisMonth']), _money(saved), _money((target - saved).clamp(0, target)),
              ]);
            }),
          ],
        ),
        pw.SizedBox(height: 18),
        _section('PAYMENT REMINDERS'),
        if (reminders.isEmpty) pw.Text('No reminders due in this month.')
        else pw.Table(
          border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFECE5DB)),
          children: [
            _headerRow(['Reminder', 'Due date', 'Amount', 'Status']),
            ...reminders.map((e) => _dataRow([
              '${e['title'] ?? ''}', '${e['dueDate'] ?? ''}'.split('T').first,
              _money(e['amount']), e['completed'] == true ? 'Done' : 'Pending',
            ])),
          ],
        ),
        pw.SizedBox(height: 24),
        pw.Divider(color: const PdfColor.fromInt(0xFFECE5DB)),
        pw.Text('Generated by Quiet Ledger. This report is a record of information entered into the app and is not a bank statement.', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
      ],
    ));
    return document.save();
  }

  static pw.TableRow _summaryRow(String label, String value) => pw.TableRow(children: [
    _cell(label, bold: true), _cell(value, align: pw.TextAlign.right, bold: true),
  ]);

  static pw.TableRow _headerRow(List<String> values) => pw.TableRow(
    decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF7F2EA)),
    children: values.map((value) => _cell(value, bold: true)).toList(),
  );

  static pw.TableRow _dataRow(List<String> values) => pw.TableRow(
    children: values.map((value) => _cell(value)).toList(),
  );

  static pw.Widget _cell(String value, {bool bold = false, pw.TextAlign align = pw.TextAlign.left}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: pw.Text(value, textAlign: align, style: pw.TextStyle(fontSize: 8, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      );

  static pw.Widget _section(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Text(title, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFF1C2B5A), letterSpacing: 1)),
  );
}
