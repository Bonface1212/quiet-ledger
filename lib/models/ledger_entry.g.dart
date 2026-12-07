part of 'ledger_entry.dart';

class LedgerEntryAdapter extends TypeAdapter<LedgerEntry> {
  @override
  final int typeId = 1;

  @override
  LedgerEntry read(BinaryReader reader) {
    final fields = <int, dynamic>{};
    final count = reader.readByte();
    for (var i = 0; i < count; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return LedgerEntry(
      title: fields[0] as String,
      category: fields[1] as String,
      type: fields[2] as String,
      amount: fields[3] as double,
      date: fields[4] as DateTime,
      note: fields[5] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, LedgerEntry obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)..write(obj.title)
      ..writeByte(1)..write(obj.category)
      ..writeByte(2)..write(obj.type)
      ..writeByte(3)..write(obj.amount)
      ..writeByte(4)..write(obj.date)
      ..writeByte(5)..write(obj.note);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => identical(this, other) ||
      other is LedgerEntryAdapter && other.typeId == typeId;
}
