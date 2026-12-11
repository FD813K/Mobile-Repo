import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daily_logbook/data.dart';
import 'package:daily_logbook/logbook_store.dart';
import 'package:daily_logbook/screens/dashboard_screen.dart';
import 'package:daily_logbook/screens/finance_screen.dart';
import 'package:daily_logbook/services/auth_error_message.dart';
import 'package:daily_logbook/services/quote_service.dart';

class _FakeQuoteService extends QuoteService {
  _FakeQuoteService()
      : super(
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'quote': 'Progress is built one day at a time.',
                'author': 'LOGBOOK student',
              }),
              200,
            ),
          ),
        );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('Firebase setup errors explain the required console action', () {
    expect(
      authErrorMessage(
        FirebaseAuthException(code: 'configuration-not-found'),
      ),
      contains('Set up Authentication'),
    );
    expect(
      authErrorMessage(
        FirebaseAuthException(code: 'operation-not-allowed'),
      ),
      contains('Email/Password provider'),
    );
  });

  test('expense and study task map conversions preserve fields and IDs', () {
    const expense = Expense(
      id: 'expense-1',
      title: 'Notebook',
      amount: 8.75,
      category: 'Study',
    );
    final restoredExpense = Expense.fromMap('expense-1', expense.toMap());
    expect(restoredExpense.id, 'expense-1');
    expect(restoredExpense.amount, 8.75);
    expect(restoredExpense.category, 'Study');

    const task = StudyTask(
      id: 'task-1',
      title: 'Database revision',
      hours: 1.5,
      course: 'Database Systems',
      type: StudyTaskType.quiz,
      description: 'Review joins',
      done: true,
    );
    final restoredTask = StudyTask.fromMap('task-1', task.toMap());
    expect(restoredTask.id, 'task-1');
    expect(restoredTask.type, StudyTaskType.quiz);
    expect(restoredTask.done, isTrue);
    expect(restoredTask.description, 'Review joins');
  });

  test('memory store performs create, update and delete without duplicates',
      () async {
    final store = LogbookStore.memory();
    addTearDown(store.dispose);
    await store.addExpense(
      const Expense(title: 'Lunch', amount: 12, category: 'Food'),
    );
    final created = store.expenses.single;
    await store.updateExpense(
      Expense(
        id: created.id,
        title: 'Lunch with team',
        amount: 14,
        category: 'Food',
      ),
    );
    expect(store.expenses, hasLength(1));
    expect(store.expenses.single.id, created.id);
    expect(store.expenses.single.title, 'Lunch with team');
    await store.deleteExpense(store.expenses.single);
    expect(store.expenses, isEmpty);

    await store.addStudyTask(
      const StudyTask(
        title: 'Review joins',
        hours: 1.5,
        course: 'Database Systems',
        type: StudyTaskType.quiz,
      ),
    );
    final task = store.studyTasks.single;
    await store.setStudyTaskDone(task, true);
    expect(store.studyHours, 1.5);
    await store.updateStudyTask(
      store.studyTasks.single.copyWith(title: 'Practice joins'),
    );
    expect(store.studyTasks, hasLength(1));
    expect(store.studyTasks.single.title, 'Practice joins');
    await store.deleteStudyTask(store.studyTasks.single);
    expect(store.studyTasks, isEmpty);
    expect(store.studyHours, 0);
  });

  testWidgets('finance search and saved category filter use stored records',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = LogbookStore.memory(
      expenses: const [
        Expense(
          id: 'food-1',
          title: 'Bus stop lunch',
          amount: 10,
          category: 'Food',
        ),
        Expense(
          id: 'study-1',
          title: 'Bus pass',
          amount: 25,
          category: 'Transport',
        ),
      ],
    );
    addTearDown(store.dispose);

    await tester.pumpWidget(MaterialApp(home: FinanceLogPage(store: store)));
    await tester.pumpAndSettle();
    expect(find.text('Bus stop lunch'), findsOneWidget);
    expect(find.text('Bus pass'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'lunch');
    await tester.pumpAndSettle();
    expect(find.text('Bus stop lunch'), findsOneWidget);
    expect(find.text('Bus pass'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'not found');
    await tester.pumpAndSettle();
    expect(find.text('No matching expenses found.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transport').last);
    await tester.pumpAndSettle();
    expect(find.text('Bus pass'), findsOneWidget);
    expect(find.text('Bus stop lunch'), findsNothing);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('finance_category_filter'), 'Transport');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(MaterialApp(home: FinanceLogPage(store: store)));
    await tester.pumpAndSettle();
    final restoredFilter = tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>),
    );
    expect(restoredFilter.initialValue, 'Transport');
  });

  testWidgets('dashboard displays a quote returned by the public API service',
      (tester) async {
    final store = LogbookStore.memory();
    addTearDown(store.dispose);
    final quoteService = _FakeQuoteService();
    addTearDown(quoteService.close);

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardPage(
          userName: 'Mina',
          store: store,
          quoteService: quoteService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('"Progress is built one day at a time."'), findsOneWidget);
    expect(find.text('- LOGBOOK student'), findsOneWidget);
  });

  testWidgets('dashboard displays a fallback quote and retries failures',
      (tester) async {
    final store = LogbookStore.memory();
    addTearDown(store.dispose);
    var requestCount = 0;
    final quoteService = QuoteService(
      client: MockClient((_) async {
        requestCount++;
        return http.Response('{}', 503);
      }),
    );
    addTearDown(quoteService.close);

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardPage(
          userName: 'Mina',
          store: store,
          quoteService: quoteService,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('"Small steps every day lead to big changes."'),
      findsOneWidget,
    );
    expect(find.textContaining('fresh quote is unavailable'), findsOneWidget);

    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(requestCount, 2);
  });
}
