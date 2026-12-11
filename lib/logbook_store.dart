import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'data.dart';

class LogbookStore extends ChangeNotifier {
  LogbookStore.forUser(String uid)
      : _uid = uid,
        _firestore = FirebaseFirestore.instance;

  LogbookStore.memory({
    List<Expense> expenses = const [],
    List<StudyTask> studyTasks = const [],
    List<Course> courses = defaultCourses,
    List<Map<String, dynamic>> goals = defaultGoals,
  })  : _uid = 'memory',
        _firestore = null,
        expenses = List.of(expenses),
        studyTasks = List.of(studyTasks),
        courses = List.of(courses),
        goals = goals.map((goal) => Map<String, dynamic>.of(goal)).toList(),
        isLoading = false;

  final String _uid;
  final FirebaseFirestore? _firestore;
  final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
      _subscriptions = [];
  final Set<String> _loadedCollections = {};
  int _nextMemoryId = 0;
  bool _initialized = false;

  List<Expense> expenses = [];
  List<StudyTask> studyTasks = [];
  List<Course> courses = [];
  List<Map<String, dynamic>> goals = [];
  final List<String> activities = [];
  bool isLoading = true;
  String? loadError;

  String get userId => _uid;

  CollectionReference<Map<String, dynamic>> _collection(String name) =>
      _firestore!.collection('users').doc(_uid).collection(name);

  double get studyHours => studyTasks
      .where((task) => task.done)
      .fold(0, (total, task) => total + task.hours);

  Future<void> initialize() async {
    if (_firestore == null || _initialized) return;
    _initialized = true;
    isLoading = true;
    loadError = null;
    _loadedCollections.clear();
    notifyListeners();

    try {
      await _seedDefaultsIfNeeded();
    } on FirebaseException catch (error, stackTrace) {
      debugPrint('Could not prepare Firestore defaults: $error\n$stackTrace');
      loadError = 'Some saved data could not be prepared. Check your '
          'Firestore configuration and try again.';
    }

    _listenToCollection(
      'expenses',
      (snapshot) => expenses = snapshot.docs
          .map((doc) => Expense.fromMap(doc.id, doc.data()))
          .toList(),
    );
    _listenToCollection(
      'studyTasks',
      (snapshot) => studyTasks = snapshot.docs
          .map((doc) => StudyTask.fromMap(doc.id, doc.data()))
          .toList(),
    );
    _listenToCollection(
      'courses',
      (snapshot) => courses = snapshot.docs
          .map((doc) => Course.fromMap(doc.id, doc.data()))
          .toList(),
    );
    _listenToCollection(
      'goals',
      (snapshot) => goals =
          snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList(),
    );
  }

  Future<void> _seedDefaultsIfNeeded() async {
    final userRef = _firestore!.collection('users').doc(_uid);
    final userSnapshot = await userRef.get();
    if (userSnapshot.data()?['defaultsSeeded'] == true) return;

    final courseRef = _collection('courses');
    final goalsRef = _collection('goals');
    final courseSnapshot = await courseRef.get();
    final goalsSnapshot = await goalsRef.get();
    final batch = _firestore!.batch();

    if (courseSnapshot.docs.isEmpty) {
      for (final course in defaultCourses) {
        batch.set(courseRef.doc(course.id), course.toMap());
      }
    }
    if (goalsSnapshot.docs.isEmpty) {
      for (final goal in defaultGoals) {
        final id = goal['id'] as String;
        batch.set(
          goalsRef.doc(id),
          {'title': goal['title'], 'done': goal['done']},
        );
      }
    }
    batch.set(userRef, {'defaultsSeeded': true}, SetOptions(merge: true));
    await batch.commit();
  }

  void _listenToCollection(
    String name,
    void Function(QuerySnapshot<Map<String, dynamic>>) onData,
  ) {
    final subscription = _collection(name).snapshots().listen(
      (snapshot) {
        onData(snapshot);
        _loadedCollections.add(name);
        _updateLoadingState();
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Could not load $name from Firestore: $error\n$stackTrace');
        loadError = 'Could not load some saved records. Check your internet '
            'connection and Firestore settings, then retry.';
        _loadedCollections.add(name);
        _updateLoadingState();
      },
    );
    _subscriptions.add(subscription);
  }

  void _updateLoadingState() {
    isLoading = _loadedCollections.length < 4;
    notifyListeners();
  }

  Future<void> retryLoading() async {
    if (_firestore == null) return;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    _initialized = false;
    await initialize();
  }

  Future<void> addExpense(Expense expense) async {
    if (_firestore == null) {
      expenses.insert(0, _withExpenseId(expense));
    } else {
      await _collection('expenses').add(expense.toMap());
    }
    _addActivity('Added expense: ${expense.title}');
    notifyListeners();
  }

  Future<void> updateExpense(Expense expense) async {
    final id = _requireId(expense.id, 'expense');
    if (_firestore == null) {
      final index = expenses.indexWhere((item) => item.id == id);
      if (index >= 0) expenses[index] = expense;
    } else {
      await _collection('expenses').doc(id).update(expense.toMap());
    }
    _addActivity('Updated expense: ${expense.title}');
    notifyListeners();
  }

  Future<void> deleteExpense(Expense expense) async {
    final id = _requireId(expense.id, 'expense');
    if (_firestore == null) {
      expenses.removeWhere((item) => item.id == id);
    } else {
      await _collection('expenses').doc(id).delete();
    }
    _addActivity('Removed expense: ${expense.title}');
    notifyListeners();
  }

  Future<void> addStudyTask(StudyTask task) async {
    if (_firestore == null) {
      studyTasks.add(_withTaskId(task));
    } else {
      await _collection('studyTasks').add(task.toMap());
    }
    _addActivity('Added study task: ${task.title}');
    notifyListeners();
  }

  Future<void> updateStudyTask(StudyTask task) async {
    final id = _requireId(task.id, 'study task');
    if (_firestore == null) {
      final index = studyTasks.indexWhere((item) => item.id == id);
      if (index >= 0) studyTasks[index] = task;
    } else {
      await _collection('studyTasks').doc(id).update(task.toMap());
    }
    _addActivity('Updated study task: ${task.title}');
    notifyListeners();
  }

  Future<void> setStudyTaskDone(StudyTask task, bool done) async {
    final id = _requireId(task.id, 'study task');
    if (_firestore == null) {
      final index = studyTasks.indexWhere((item) => item.id == id);
      if (index >= 0) studyTasks[index] = task.copyWith(done: done);
    } else {
      await _collection('studyTasks').doc(id).update({'done': done});
    }
    if (done) _addActivity('Completed task: ${task.title}');
    notifyListeners();
  }

  Future<void> deleteStudyTask(StudyTask task) async {
    final id = _requireId(task.id, 'study task');
    if (_firestore == null) {
      studyTasks.removeWhere((item) => item.id == id);
    } else {
      await _collection('studyTasks').doc(id).delete();
    }
    _addActivity('Removed study task: ${task.title}');
    notifyListeners();
  }

  Future<void> addCourse(String name) async {
    final course = Course(name: name, icon: Icons.menu_book, color: primary);
    if (_firestore == null) {
      courses.add(course.copyWithId(_memoryId('course')));
    } else {
      await _collection('courses').add(course.toMap());
    }
    _addActivity('Added course: $name');
    notifyListeners();
  }

  Future<void> deleteCourse(Course course) async {
    final id = _requireId(course.id, 'course');
    if (_firestore == null) {
      courses.removeWhere((item) => item.id == id);
    } else {
      await _collection('courses').doc(id).delete();
    }
    _addActivity('Removed course: ${course.name}');
    notifyListeners();
  }

  Future<void> updateGoalTitle(
    Map<String, dynamic> goal,
    String title,
  ) async {
    final id = _requireId(goal['id'] as String?, 'goal');
    if (_firestore == null) {
      final index = goals.indexWhere((item) => item['id'] == id);
      if (index >= 0) goals[index]['title'] = title;
    } else {
      await _collection('goals').doc(id).update({'title': title});
    }
    _addActivity('Updated goal: $title');
    notifyListeners();
  }

  Future<void> setGoalDone(Map<String, dynamic> goal, bool done) async {
    final id = _requireId(goal['id'] as String?, 'goal');
    if (_firestore == null) {
      final index = goals.indexWhere((item) => item['id'] == id);
      if (index >= 0) goals[index]['done'] = done;
    } else {
      await _collection('goals').doc(id).update({'done': done});
    }
    if (done) _addActivity('Finished goal: ${goal['title']}');
    notifyListeners();
  }

  void _addActivity(String message) {
    activities.insert(0, message);
    if (activities.length > 20) activities.removeLast();
  }

  String _memoryId(String prefix) => '${prefix}_${_nextMemoryId++}';

  Expense _withExpenseId(Expense expense) => Expense(
        id: expense.id ?? _memoryId('expense'),
        title: expense.title,
        amount: expense.amount,
        category: expense.category,
      );

  StudyTask _withTaskId(StudyTask task) => task.copyWith(
        id: task.id ?? _memoryId('task'),
      );

  String _requireId(String? id, String entity) {
    if (id == null || id.isEmpty) {
      throw StateError('Cannot update or delete a $entity without an ID.');
    }
    return id;
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}

extension on Course {
  Course copyWithId(String id) => Course(
        id: id,
        name: name,
        icon: icon,
        color: color,
      );
}
