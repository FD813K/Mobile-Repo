import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../data.dart';
import '../logbook_store.dart';
import '../services/quote_service.dart';
import '../widgets/app_card.dart';
import '../widgets/summary_card.dart';
import '../widgets/main_navigation_bar.dart';
import 'study_screen.dart';
import 'finance_screen.dart';

class DashboardPage extends StatefulWidget {
  final String userName;
  final LogbookStore store;
  final QuoteService? quoteService;

  const DashboardPage({
    super.key,
    required this.userName,
    required this.store,
    this.quoteService,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final QuoteService _quoteService;
  MotivationalQuote? _quote;
  bool _quoteLoading = true;
  String? _quoteError;

  @override
  void initState() {
    super.initState();
    _quoteService = widget.quoteService ?? QuoteService();
    _loadQuote();
  }

  Future<void> _loadQuote() async {
    setState(() {
      _quoteLoading = true;
      _quoteError = null;
    });
    try {
      final quote = await _quoteService.fetchRandomQuote();
      if (mounted) setState(() => _quote = quote);
    } on TimeoutException {
      if (mounted) {
        setState(() => _quoteError = 'The quote request timed out.');
      }
    } on http.ClientException {
      if (mounted) {
        setState(() => _quoteError = 'The quote service is offline.');
      }
    } on FormatException {
      if (mounted) {
        setState(() => _quoteError = 'The quote could not be read.');
      }
    } on QuoteApiException {
      if (mounted) {
        setState(() => _quoteError = 'The quote service is offline.');
      }
    } finally {
      if (mounted) setState(() => _quoteLoading = false);
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } on FirebaseAuthException {
      if (mounted) showMessage(context, 'Could not log out. Please try again.');
    }
  }

  Future<void> editGoal(int index) async {
    final updatedTitle = await showDialog<String>(
      context: context,
      builder: (context) => _EditGoalDialog(
        initialTitle: widget.store.goals[index]['title'] as String,
      ),
    );

    if (!mounted || updatedTitle == null) return;
    final oldTitle = widget.store.goals[index]['title'] as String;
    if (oldTitle == updatedTitle) return;

    try {
      await widget.store
          .updateGoalTitle(widget.store.goals[index], updatedTitle);
      if (mounted) showMessage(context, 'Goal updated');
    } on FirebaseException {
      if (mounted) showMessage(context, 'Could not update the goal.');
    }
  }

  void navigateTo(int index) {
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => FinanceLogPage(
                  userName: widget.userName,
                  store: widget.store,
                )),
      ).then((value) {
        if (mounted) setState(() {});
      });
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => StudyLogPage(
                  userName: widget.userName,
                  store: widget.store,
                )),
      ).then((value) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    if (widget.quoteService == null) _quoteService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar:
          MainNavigationBar(selectedIndex: 0, onTap: navigateTo),
      body: AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) {
          if (widget.store.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 92,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 50),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'Welcome back,',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: textGrey,
                                    fontSize: 13,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: textDark,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  todayText(),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: textGrey, fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: OutlinedButton(
                              onPressed: () {
                                _logout();
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: textDark,
                                backgroundColor: surface,
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                side:
                                    const BorderSide(color: Color(0xFFDDE8E3)),
                                overlayColor: primary.withValues(alpha: 0.1),
                                elevation: 2,
                                shadowColor: primary.withValues(alpha: 0.18),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Icon(Icons.logout, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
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
                    const SizedBox(height: 20),
                  ],
                  const SizedBox(height: 24),
                  const SectionTitle('Today at a glance'),
                  const SizedBox(height: 12),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: LayoutBuilder(
                        builder: (context, constraints) => GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: constraints.maxWidth >= 520 ? 4 : 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1,
                          children: [
                            SummaryCard(
                              title: 'Study hours',
                              value: widget.store.studyHours.toStringAsFixed(1),
                              icon: Icons.timer_outlined,
                              color: primary,
                            ),
                            SummaryCard(
                              title: 'Total expenses',
                              value:
                                  '\$${totalExpenses(widget.store.expenses).toStringAsFixed(2)}',
                              icon: Icons.account_balance_wallet_outlined,
                              color: pink,
                            ),
                            SummaryCard(
                              title: 'Completed goals',
                              value:
                                  '${completedGoals(widget.store.goals)}/${widget.store.goals.length}',
                              icon: Icons.emoji_events_outlined,
                              color: green,
                            ),
                            SummaryCard(
                              title: 'Pending tasks',
                              value: '${pendingTasks(widget.store.studyTasks)}',
                              icon: Icons.pending_actions_outlined,
                              color: orange,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const SectionTitle('Daily goals'),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: widget.store.goals.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final goal = widget.store.goals[index];
                        final goalTitle = goal['title'] as String;
                        final done = goal['done'] as bool? ?? false;
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(8, 1, 12, 1),
                          child: Row(
                            children: [
                              Checkbox(
                                value: done,
                                activeColor: primary,
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onChanged: (value) async {
                                  if (value == null) return;
                                  try {
                                    await widget.store.setGoalDone(goal, value);
                                  } on FirebaseException {
                                    if (context.mounted) {
                                      showMessage(context,
                                          'Could not update the goal.');
                                    }
                                  }
                                },
                              ),
                              Expanded(
                                child: Text(
                                  goalTitle,
                                  style: TextStyle(
                                    color: done ? textGrey : textDark,
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit goal: $goalTitle',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => editGoal(index),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: done
                                      ? const Color(0xFFE7F4F0)
                                      : const Color(0xFFFFF2E5),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  done ? 'Done' : 'Open',
                                  style: TextStyle(
                                    color: done ? primary : orange,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                  const SectionTitle('Quick access'),
                  const SizedBox(height: 12),
                  _QuickAccessRow(
                    label: 'Finance log',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => FinanceLogPage(
                                  userName: widget.userName,
                                  store: widget.store,
                                )),
                      ).then((value) {
                        if (mounted) setState(() {});
                      });
                    },
                  ),
                  const SizedBox(height: 7),
                  _QuickAccessRow(
                    label: 'Study log',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => StudyLogPage(
                                  userName: widget.userName,
                                  store: widget.store,
                                )),
                      ).then((value) {
                        if (mounted) setState(() {});
                      });
                    },
                  ),
                  const SizedBox(height: 26),
                  const SectionTitle('This week'),
                  const SizedBox(height: 12),
                  AppCard(
                    child: SizedBox(
                      height: 54,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: const [
                          Bar('Mon', 2.0),
                          Bar('Tue', 3.5),
                          Bar('Wed', 1.0),
                          Bar('Thu', 4.0),
                          Bar('Fri', 2.5),
                          Bar('Sat', 0.5),
                          Bar('Sun', 3.0),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const SectionTitle('Recent activity'),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: widget.store.activities.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: Text(
                              'Your recent updates will appear here.',
                              style: TextStyle(color: textGrey, fontSize: 12),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: widget.store.activities.length > 6
                                ? 6
                                : widget.store.activities.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) => Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 9),
                              child: Text(
                                widget.store.activities[index],
                                style: const TextStyle(
                                    color: textGrey, fontSize: 12),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 26),
                  const SectionTitle('Daily motivation'),
                  const SizedBox(height: 12),
                  _buildQuoteCard(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuoteCard() {
    if (_quoteLoading) {
      return const AppCard(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }
    final quote = _quote ??
        const MotivationalQuote(
          text: 'Small steps every day lead to big changes.',
          author: 'LOGBOOK',
        );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '"${quote.text}"',
            style: const TextStyle(
              color: textDark,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '- ${quote.author}',
                  style: const TextStyle(color: textGrey, fontSize: 12),
                ),
              ),
              if (_quoteError != null)
                TextButton.icon(
                  onPressed: _loadQuote,
                  icon: const Icon(Icons.refresh, size: 17),
                  label: const Text('Retry'),
                ),
            ],
          ),
          if (_quoteError != null)
            const Text(
              'A fresh quote is unavailable right now. Here is a little '
              'encouragement while you keep going.',
              style: TextStyle(color: textGrey, fontSize: 12),
            ),
        ],
      ),
    );
  }
}

class _QuickAccessRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickAccessRow({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: primary.withValues(alpha: 0.12),
        highlightColor: primary.withValues(alpha: 0.06),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFDDE8E3)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C0C4037),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F4F0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: primary,
                  size: 19,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditGoalDialog extends StatefulWidget {
  final String initialTitle;

  const _EditGoalDialog({required this.initialTitle});

  @override
  State<_EditGoalDialog> createState() => _EditGoalDialogState();
}

class _EditGoalDialogState extends State<_EditGoalDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialTitle);
  }

  void saveGoal() {
    if (!formKey.currentState!.validate()) return;
    Navigator.pop(context, controller.text.trim());
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit daily goal'),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: inputStyle('Goal title', Icons.flag_outlined),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Please enter a goal title'
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: saveGoal,
          child: const Text('Save goal'),
        ),
      ],
    );
  }
}
