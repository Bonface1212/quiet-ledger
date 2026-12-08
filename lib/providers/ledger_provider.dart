import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/ledger_entry.dart';

final ledgerEntriesProvider =
    StateNotifierProvider<LedgerNotifier, List<LedgerEntry>>((ref) {
  return LedgerNotifier(Hive.box<LedgerEntry>('ledgerEntriesBox'));
});

class LedgerNotifier extends StateNotifier<List<LedgerEntry>> {
  final Box<LedgerEntry> box;

  LedgerNotifier(Box<LedgerEntry> box)
      : box = box,
        super(_sortEntries(box.values));

  Future<void> add(LedgerEntry entry) async {
    await box.add(entry);
    state = _sortEntries(box.values);
  }

  Future<void> update(LedgerEntry entry) async {
    await entry.save();
    state = _sortEntries(box.values);
  }

  Future<void> delete(LedgerEntry entry) async {
    await entry.delete();
    state = _sortEntries(box.values);
  }
}

List<LedgerEntry> _sortEntries(Iterable<LedgerEntry> entries) {
  final values = entries.toList();
  values.sort((a, b) => b.date.compareTo(a.date));
  return values;
}
