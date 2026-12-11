import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data.dart';
import '../logbook_store.dart';
import '../widgets/app_card.dart';
import '../widgets/summary_card.dart';
import '../widgets/main_navigation_bar.dart';
import 'add_expense_screen.dart';
import 'dashboard_screen.dart';
import 'expense_detail_screen.dart';
import 'study_screen.dart';

class FinanceLogPage extends StatefulWidget {
  final String userName;
  final LogbookStore store;

  const FinanceLogPage({
    super.key,
    required this.store,
    this.userName = 'there',
  });

  @override
  State<FinanceLogPage> createState() => _FinanceLogPageState();
}

class _FinanceLogPageState extends State<FinanceLogPage> {
  static const _categoryPreferenceKey = 'finance_category_filter';
  final searchController = TextEditingController();
  String searchText = '';
  String selectedCategory = 'All categories';

  @override
  void initState() {
    super.initState();
    _loadSavedCategory();
  }

  Future<void> _loadSavedCategory() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedCategory = preferences.getString(_categoryPreferenceKey);
      if (mounted && savedCategory != null) {
        setState(() => selectedCategory = savedCategory);
      }
    } on PlatformException {
      if (mounted) showMessage(context, 'Could not load the saved filter.');
    }
  }

  Future<void> _saveCategory(String category) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        _categoryPreferenceKey,
        category,
      );
      if (!saved && mounted) {
        showMessage(context, 'Could not save the selected filter.');
      }
    } on PlatformException {
      if (mounted) showMessage(context, 'Could not save the selected filter.');
    }
  }

  Future<void> addExpense() async {
    final expense = await Navigator.push<Expense>(
      context,
      MaterialPageRoute(builder: (context) => const AddExpensePage()),
    );
    if (!mounted || expense == null) return;
    try {
      await widget.store.addExpense(expense);
      if (mounted) showMessage(context, 'Expense added');
    } on FirebaseException {
      if (mounted) showMessage(context, 'Could not save the expense.');
    }
  }

  Future<void> editExpense(Expense expense) async {
    try {
      await widget.store.updateExpense(expense);
      if (mounted) showMessage(context, 'Expense updated');
    } on FirebaseException {
      if (mounted) showMessage(context, 'Could not update the expense.');
    }
  }

  Future<void> removeExpense(Expense expense) async {
    try {
      await widget.store.deleteExpense(expense);
      if (mounted) showMessage(context, 'Expense deleted');
    } on FirebaseException {
      if (mounted) showMessage(context, 'Could not delete the expense.');
    }
  }

  Future<void> openExpense(Expense expense) async {
    final updatedExpense = await Navigator.push<Expense>(
      context,
      MaterialPageRoute(
        builder: (context) => ExpenseDetailPage(expense: expense),
      ),
    );
    if (!mounted || updatedExpense == null) return;
    await editExpense(updatedExpense);
  }

  void navigateTo(int index) {
    if (index == 0) {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => DashboardPage(
                  userName: widget.userName,
                  store: widget.store,
                )),
      );
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => StudyLogPage(
                  userName: widget.userName,
                  store: widget.store,
                )),
      );
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar:
          MainNavigationBar(selectedIndex: 1, onTap: navigateTo),
      appBar: AppBar(
        title: const Text('Finance log'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child:
              ColoredBox(color: Color(0xFFDDE8E3), child: SizedBox(height: 1)),
        ),
      ),
      body: AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) {
          if (widget.store.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final expenses = widget.store.expenses;
          final spent = totalExpenses(expenses);
          final balance = income - spent;
          final spentShare =
              income <= 0 ? 0 : (spent / income).clamp(0.0, 1.0).toDouble();
          final categories = <String>{
            'All categories',
            ...expenses.map((expense) => expense.category),
          }.toList();
          final activeCategory = categories.contains(selectedCategory)
              ? selectedCategory
              : 'All categories';
          final filteredExpenses = expenses.where((expense) {
            final query = searchText.toLowerCase();
            final matchesSearch = expense.title.toLowerCase().contains(query) ||
                expense.category.toLowerCase().contains(query);
            final matchesCategory = activeCategory == 'All categories' ||
                expense.category == activeCategory;
            return matchesSearch && matchesCategory;
          }).toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.store.loadError != null) ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.store.loadError!,
                          style: const TextStyle(color: accentRed),
                        ),
                        TextButton(
                          onPressed: widget.store.retryLoading,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'Current balance',
                  style: TextStyle(
                    color: textGrey,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${balance.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: textDark,
                    fontSize: 36,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 8,
                  child: LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      children: [
                        Container(color: textDark),
                        Positioned(
                          right: 0,
                          top: 0,
                          bottom: 0,
                          child: SizedBox(
                            width: constraints.maxWidth * spentShare,
                            child: const ColoredBox(color: accentRed),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'income \$${income.toStringAsFixed(2)}',
                      style: const TextStyle(color: textGrey, fontSize: 11),
                    ),
                    Text(
                      'spent \$${spent.toStringAsFixed(2)}',
                      style: const TextStyle(color: textGrey, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Table(
                    border: const TableBorder(
                      verticalInside: BorderSide(color: Color(0xFFE8EEEB)),
                    ),
                    children: [
                      TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: SummaryCard(
                              title: 'Total income',
                              value: '\$${income.toStringAsFixed(2)}',
                              icon: Icons.arrow_downward,
                              color: green,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: SummaryCard(
                              title: 'Total expenses',
                              value: '\$${spent.toStringAsFixed(2)}',
                              icon: Icons.arrow_upward,
                              color: pink,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionTitle('Add an expense'),
                const SizedBox(height: 9),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: addExpense,
                    icon: const Icon(Icons.add),
                    label: const Text('Add expense'),
                  ),
                ),
                const SizedBox(height: 20),
                const SectionTitle('Recorded expenses'),
                const SizedBox(height: 9),
                TextField(
                  controller: searchController,
                  decoration: inputStyle('Search expenses', Icons.search),
                  onChanged: (value) =>
                      setState(() => searchText = value.trim()),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: activeCategory,
                  decoration: inputStyle('Category filter', Icons.filter_list),
                  items: categories
                      .map(
                        (category) => DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: (category) {
                    if (category == null) return;
                    setState(() => selectedCategory = category);
                    _saveCategory(category);
                  },
                ),
                const SizedBox(height: 9),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: expenses.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No expenses yet.',
                              style: TextStyle(color: textGrey)),
                        )
                      : filteredExpenses.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'No matching expenses found.',
                                style: TextStyle(color: textGrey),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredExpenses.length,
                              itemBuilder: (context, index) {
                                final expense = filteredExpenses[index];
                                return Column(
                                  children: [
                                    if (index > 0) const Divider(height: 1),
                                    InkWell(
                                      onTap: () => openExpense(expense),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    expense.title,
                                                    style: const TextStyle(
                                                        color: textDark,
                                                        fontWeight:
                                                            FontWeight.w500),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(expense.category,
                                                      style: const TextStyle(
                                                          color: textGrey,
                                                          fontSize: 11)),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              '-\$${expense.amount.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                color: accentRed,
                                                fontWeight: FontWeight.w500,
                                                fontFeatures: [
                                                  FontFeature.tabularFigures()
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              tooltip:
                                                  'Delete ${expense.title}',
                                              visualDensity:
                                                  VisualDensity.compact,
                                              onPressed: () =>
                                                  removeExpense(expense),
                                              icon: const Icon(
                                                  Icons.delete_outline),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back to Dashboard'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textDark,
                      backgroundColor: surface,
                      side: const BorderSide(color: Color(0xFFDDE8E3)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
