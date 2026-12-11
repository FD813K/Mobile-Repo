import 'package:flutter/material.dart';
import '../data.dart';

class AddExpensePage extends StatefulWidget {
  final Expense? initialExpense;

  const AddExpensePage({super.key, this.initialExpense});

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController titleController;
  late final TextEditingController amountController;
  late final TextEditingController categoryController;

  @override
  void initState() {
    super.initState();
    final expense = widget.initialExpense;
    titleController = TextEditingController(text: expense?.title ?? '');
    amountController = TextEditingController(
      text: expense?.amount.toString() ?? '',
    );
    categoryController = TextEditingController(text: expense?.category ?? '');
  }

  void saveExpense() {
    if (!formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      Expense(
        id: widget.initialExpense?.id,
        title: titleController.text.trim(),
        amount: double.parse(amountController.text.trim()),
        category: categoryController.text.trim(),
      ),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialExpense == null ? 'Add an expense' : 'Edit expense',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: Column(
            children: [
              TextFormField(
                controller: titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: inputStyle('Expense title', Icons.shopping_bag),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter an expense title'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: inputStyle('Amount', Icons.attach_money),
                validator: (value) {
                  final amount = double.tryParse(value?.trim() ?? '');
                  if (amount == null || !amount.isFinite || amount <= 0) {
                    return 'Enter a valid positive amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: categoryController,
                textCapitalization: TextCapitalization.words,
                decoration: inputStyle('Category', Icons.category_outlined),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a category'
                    : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saveExpense,
                  child: Text(
                    widget.initialExpense == null
                        ? 'Save expense'
                        : 'Update expense',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
