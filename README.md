# Quiet Ledger

**You lend. You plan. You stay financially clear.**

Quiet Ledger is an offline-first personal finance manager built with Flutter. The Android app name is displayed as **Quiet Ledger**. It keeps personal financial records on the device and provides tools to understand monthly cash flow, plan spending, save toward goals, track money lent or borrowed, and keep payment dates visible.

## Finance workspace

- Record income and expenses with categories, notes, and dates.
- Edit or delete transactions.
- Review monthly income, spending, net cash flow, savings rate, and spending by category.
- Create category budgets and monitor monthly usage and overspending.
- Create savings goals and record contributions.
- Track money lent and borrowed, outstanding balances, and individual repayments.
- Keep a financial calendar with due-date reminders and local device notifications.
- Optionally protect the app with fingerprint, face unlock, or the device screen-lock credential.
- Automatically archive completed months without deleting the original ledger records.
- Export the current month or any archived month as a separate PDF statement.

## Monthly records

At the beginning of a new month, Quiet Ledger closes the previous month into a saved archive when the app is running or next opened. The dashboard starts calculating the new month from its own dated records; prior records remain available in Activity and Monthly Records.

Each PDF includes the month's income and expenses, net cash flow, lending and borrowing balances, repayments, budgets, savings progress, and reminders recorded for that month.

PDF export opens Android's print/save dialog. Choose **Save as PDF** to store each monthly statement on the device or another supported destination.

## Privacy and storage

- Financial records are stored locally on the device using Hive.
- No account or cloud sync is required.
- Monthly archives remain on the device; users can export and restore a complete JSON backup, or save monthly PDFs separately, before changing or resetting phones.
- Local reminder notifications are scheduled on the device and are not messages sent to other people.
- App lock uses the Android device authentication method; Quiet Ledger does not store a separate biometric template or device PIN.
- JSON backup files are not encrypted by the app. Store them somewhere private and protected; app lock does not encrypt the underlying local database or exported backup.

## Technology

- Flutter / Dart
- Hive local database
- Riverpod state management
- flutter_local_notifications
- PDF generation and sharing

## Development

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

The project is under active development. Run the analysis, tests, and Android build on the target device before treating a release as production-ready.
