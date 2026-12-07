import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ledger_entry.dart';
import '../providers/ledger_provider.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});
  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final amount = TextEditingController();
  final note = TextEditingController();
  String type = 'expense';
  String category = 'Food';

  final incomeCategories = ['Salary', 'Business', 'Gift', 'Interest', 'Other'];
  final expenseCategories = ['Food', 'Transport', 'Rent', 'Bills', 'Shopping', 'Health', 'Education', 'Other'];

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
      appBar: AppBar(title: const Text('Add transaction')),
      body: Form(
        key: formKey,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'expense', label: Text('Expense'), icon: Icon(Icons.north_east)),
              ButtonSegment(value: 'income', label: Text('Income'), icon: Icon(Icons.south_west)),
            ],
            selected: {type},
            onSelectionChanged: (v) => setState(() => type = v.first),
          ),
          const SizedBox(height: 20),
          TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Description'),
            validator: (v) => v == null || v.trim().isEmpty ? 'Enter a description' : null),
          const SizedBox(height: 14),
          TextFormField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount (KSh)'),
            validator: (v) {
              final n = double.tryParse(v ?? '');
              return n == null || n <= 0 ? 'Enter an amount greater than zero' : null;
            }),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => setState(() => category = v ?? categories.first),
          ),
          const SizedBox(height: 14),
          TextFormField(controller: note, maxLines: 2, decoration: const InputDecoration(labelText: 'Private note (optional)')),
          const SizedBox(height: 26),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await ref.read(ledgerEntriesProvider.notifier).add(LedgerEntry(
                title: title.text.trim(), category: category, type: type,
                amount: double.parse(amount.text), date: DateTime.now(),
                note: note.text.trim().isEmpty ? null : note.text.trim(),
              ));
              if (context.mounted) Navigator.pop(context);
            },
            child: const Padding(padding: EdgeInsets.all(14), child: Text('Save transaction')),
          ),
        ]),
      ),
    );
  }
}
