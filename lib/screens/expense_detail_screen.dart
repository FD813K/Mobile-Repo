import 'package:flutter/material.dart';
import '../data.dart';
import 'add_expense_screen.dart';
import '../widgets/app_card.dart';

class ExpenseDetailPage extends StatelessWidget {
  final Expense expense;

  const ExpenseDetailPage({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense details'),
        actions: [
          IconButton(
            tooltip: 'Edit expense',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final updated = await Navigator.push<Expense>(
                context,
                MaterialPageRoute(
                  builder: (context) => AddExpensePage(initialExpense: expense),
                ),
              );
              if (!context.mounted || updated == null) return;
              Navigator.pop(context, updated);
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(expense.title,
                  style: const TextStyle(
                      color: textDark,
                      fontSize: 24,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 18),
              _DetailLine(
                  label: 'Amount',
                  value: '\$${expense.amount.toStringAsFixed(2)}'),
              const SizedBox(height: 10),
              _DetailLine(label: 'Category', value: expense.category),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;

  const _DetailLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: textGrey)),
        ),
        Text(value,
            style:
                const TextStyle(color: textDark, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
