import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ledger_entry.dart';
import '../providers/ledger_provider.dart';

class EditTransactionScreen extends ConsumerStatefulWidget {
  final LedgerEntry entry;
  const EditTransactionScreen({super.key, required this.entry});

  @override
  ConsumerState<EditTransactionScreen> createState() => _EditTransactionScreenState();
}

class _EditTransactionScreenState extends ConsumerState<EditTransactionScreen> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController title;
  late final TextEditingController amount;
  late final TextEditingController note;
  late String type;
  late String category;
  late DateTime date;

  static const incomeCategories = ['Salary', 'Business', 'Gift', 'Interest', 'Other'];
  static const expenseCategories = ['Food', 'Transport', 'Rent', 'Bills', 'Shopping', 'Health', 'Education', 'Other'];

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    title = TextEditingController(text: entry.title);
    amount = TextEditingController(text: entry.amount.toString());
    note = TextEditingController(text: entry.note ?? '');
    type = entry.type;
    category = entry.category;
    date = entry.date;
  }

  @override
  void dispose() {
    title.dispose();
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = type == 'income' ? incomeCategories : expenseCategories;
    if (!categories.contains(category)) category = categories.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit transaction')),
      body: Form(
        key: formKey,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'expense', label: Text('Expense'), icon: Icon(Icons.north_east)),
              ButtonSegment(value: 'income', label: Text('Income'), icon: Icon(Icons.south_west)),
            ],
            selected: {type},
            onSelectionChanged: (value) => setState(() {
              type = value.first;
              category = type == 'income' ? incomeCategories.first : expenseCategories.first;
            }),
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: title,
            decoration: const InputDecoration(labelText: 'Description'),
            validator: (value) => value == null || value.trim().isEmpty ? 'Enter a description' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount (KSh)'),
            validator: (value) {
              final number = double.tryParse(value ?? '');
              return number == null || number <= 0 ? 'Enter an amount greater than zero' : null;
            },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: categories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => category = value ?? categories.first),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () async {
              final selected = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (selected != null) setState(() => date = selected);
            },
            icon: const Icon(Icons.calendar_today),
            label: Text('Date: ${date.day}/${date.month}/${date.year}'),
          ),
          const SizedBox(height: 14),
          TextFormField(controller: note, maxLines: 2, decoration: const InputDecoration(labelText: 'Private note (optional)')),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              widget.entry
                ..title = title.text.trim()
                ..amount = double.parse(amount.text)
                ..type = type
                ..category = category
                ..date = date
                ..note = note.text.trim().isEmpty ? null : note.text.trim();
              await ref.read(ledgerEntriesProvider.notifier).update(widget.entry);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save changes'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete transaction?'),
                  content: const Text('This removes the transaction from your active ledger. Any monthly PDF already archived remains unchanged.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                  ],
                ),
              );
              if (confirm == true) {
                await ref.read(ledgerEntriesProvider.notifier).delete(widget.entry);
                if (context.mounted) Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete transaction'),
          ),
        ]),
      ),
    );
  }
}
