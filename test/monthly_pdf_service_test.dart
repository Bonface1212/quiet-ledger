import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiet_ledger/services/monthly_pdf_service.dart';

void main() {
  test('monthly report generates a readable PDF document', () async {
    final bytes = await MonthlyPdfService.build({
      'month': '2026-11',
      'transactions': [
        {
          'title': 'Salary',
          'category': 'Salary',
          'type': 'income',
          'amount': 50000.0,
          'date': '2026-11-01T09:00:00.000',
          'note': '',
        },
        {
          'title': 'Rent',
          'category': 'Rent',
          'type': 'expense',
          'amount': 12000.0,
          'date': '2026-11-02T09:00:00.000',
          'note': '',
        },
      ],
      'legacyPeopleRecords': [],
      'loans': [],
      'budgets': [],
      'goals': [],
      'reminders': [],
    });

    expect(bytes, isNotEmpty);
    expect(latin1.decode(bytes.take(4).toList()), '%PDF');
  });
}
