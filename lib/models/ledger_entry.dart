import 'package:hive/hive.dart';

part 'ledger_entry.g.dart';

@HiveType(typeId: 1)
class LedgerEntry extends HiveObject {
  @HiveField(0) String title;
  @HiveField(1) String category;
  @HiveField(2) String type;
  @HiveField(3) double amount;
  @HiveField(4) DateTime date;
  @HiveField(5) String? note;

  LedgerEntry({required this.title, required this.category, required this.type,
    required this.amount, required this.date, this.note});
}
