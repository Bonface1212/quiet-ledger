import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/ledger_entry.dart';

final ledgerEntriesProvider =
    StateNotifierProvider<LedgerNotifier, List<LedgerEntry>>((ref) {
  return LedgerNotifier(Hive.box<LedgerEntry>('ledgerEntriesBox'));
});

class LedgerNotifier extends StateNotifier<List<LedgerEntry>> {
  final Box<LedgerEntry> box;
  LedgerNotifier(this.box) : super(_sorted());

  List<LedgerEntry> _sorted() {
    final values = box.values.toList();
    values.sort((a, b) => b.date.compareTo(a.date));
    return values;
  }

  Future<void> add(LedgerEntry entry) async {
    await box.add(entry);
    state = _sorted();
  }
}
