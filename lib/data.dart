import 'package:flutter/material.dart';

class Expense {
  final String? id;
  final String title;
  final double amount;
  final String category;

  const Expense({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'amount': amount,
        'category': category,
      };

  factory Expense.fromMap(String id, Map<String, dynamic> map) {
    return Expense(
      id: id,
      title: map['title'] as String? ?? '',
      amount: _readDouble(map['amount']),
      category: map['category'] as String? ?? '',
    );
  }
}

enum StudyTaskType {
  assignment('Assignment', 'assignments'),
  quiz('Quiz', 'quizzes'),
  exam('Exam', 'exams'),
  project('Project', 'projects'),
  reading('Reading', 'readings'),
  studySession('Study session', 'study sessions');

  final String label;
  final String pluralLabel;

  const StudyTaskType(this.label, this.pluralLabel);
}

class StudyTask {
  final String? id;
  final String title;
  final double hours;
  final String course;
  final StudyTaskType type;
  final String description;
  final bool done;

  const StudyTask({
    this.id,
    required this.title,
    required this.hours,
    required this.course,
    required this.type,
    this.description = '',
    this.done = false,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'hours': hours,
        'course': course,
        'type': type.name,
        'description': description,
        'done': done,
      };

  factory StudyTask.fromMap(String id, Map<String, dynamic> map) {
    final rawType = map['type'];
    final taskType = StudyTaskType.values.firstWhere(
      (type) => type.name == rawType,
      orElse: () => StudyTaskType.studySession,
    );
    return StudyTask(
      id: id,
      title: map['title'] as String? ?? '',
      hours: _readDouble(map['hours']),
      course: map['course'] as String? ?? '',
      type: taskType,
      description: map['description'] as String? ?? '',
      done: map['done'] as bool? ?? false,
    );
  }

  StudyTask copyWith({
    String? id,
    String? title,
    double? hours,
    String? course,
    StudyTaskType? type,
    String? description,
    bool? done,
  }) {
    return StudyTask(
      id: id ?? this.id,
      title: title ?? this.title,
      hours: hours ?? this.hours,
      course: course ?? this.course,
      type: type ?? this.type,
      description: description ?? this.description,
      done: done ?? this.done,
    );
  }
}

class Course {
  final String? id;
  final String name;
  final IconData icon;
  final Color color;

  const Course({
    this.id,
    required this.name,
    required this.icon,
    required this.color,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'iconCodePoint': icon.codePoint,
        'colorValue': color.toARGB32(),
      };

  factory Course.fromMap(String id, Map<String, dynamic> map) {
    final iconsByCodePoint = {
      Icons.phone_android.codePoint: Icons.phone_android,
      Icons.storage.codePoint: Icons.storage,
      Icons.engineering.codePoint: Icons.engineering,
      Icons.account_tree.codePoint: Icons.account_tree,
      Icons.wifi.codePoint: Icons.wifi,
      Icons.menu_book.codePoint: Icons.menu_book,
    };
    final iconCodePoint = map['iconCodePoint'];
    final colorValue = map['colorValue'];
    return Course(
      id: id,
      name: map['name'] as String? ?? '',
      icon: iconCodePoint is int
          ? iconsByCodePoint[iconCodePoint] ?? Icons.menu_book
          : Icons.menu_book,
      color: Color(colorValue is int ? colorValue : primary.toARGB32()),
    );
  }
}

double _readDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

const Color primary = Color(0xFF087F70);
const Color primaryDark = Color(0xFF075F55);
const Color background = Color(0xFFEAF2EF);
const Color surface = Color(0xFFFFFFFF);
const Color green = Color(0xFF2D8A72);
const Color orange = Color(0xFFE0A15B);
const Color pink = Color(0xFFD77B83);
const Color blue = Color(0xFF6F91A7);
const Color textDark = Color(0xFF17352F);
const Color textGrey = Color(0xFF71817A);
const Color accentRed = Color(0xFFC65B4B);

const double income = 1500;

const List<Course> defaultCourses = [
  Course(
    id: 'mobile_app_development',
    name: 'Mobile App Development',
    icon: Icons.phone_android,
    color: primary,
  ),
  Course(
    id: 'database_systems',
    name: 'Database Systems',
    icon: Icons.storage,
    color: green,
  ),
  Course(
    id: 'software_engineering',
    name: 'Software Engineering',
    icon: Icons.engineering,
    color: orange,
  ),
  Course(
    id: 'data_structures',
    name: 'Data Structures',
    icon: Icons.account_tree,
    color: pink,
  ),
  Course(
    id: 'computer_networks',
    name: 'Computer Networks',
    icon: Icons.wifi,
    color: blue,
  ),
];

const List<Map<String, dynamic>> defaultGoals = [
  {'id': 'goal_1', 'title': 'Read Flutter chapter 5', 'done': true},
  {'id': 'goal_2', 'title': 'Finish assignment draft', 'done': false},
  {'id': 'goal_3', 'title': 'Revise for database quiz', 'done': false},
  {'id': 'goal_4', 'title': 'Walk for 20 minutes', 'done': true},
  {'id': 'goal_5', 'title': "Plan tomorrow's schedule", 'done': false},
];

int completedGoals(Iterable<Map<String, dynamic>> goals) =>
    goals.where((goal) => goal['done'] == true).length;

int pendingTasks(Iterable<StudyTask> tasks) =>
    tasks.where((task) => !task.done).length;

double totalExpenses(Iterable<Expense> expenses) =>
    expenses.fold(0, (total, expense) => total + expense.amount);

String courseTaskSummary(Course course, Iterable<StudyTask> tasks) {
  final pendingCounts = <StudyTaskType, int>{};
  for (final task in tasks) {
    if (task.course == course.name && !task.done) {
      pendingCounts[task.type] = (pendingCounts[task.type] ?? 0) + 1;
    }
  }

  if (pendingCounts.isEmpty) return 'No pending work';

  final summaries = <String>[];
  for (final type in StudyTaskType.values) {
    final count = pendingCounts[type] ?? 0;
    if (count == 0) continue;

    final typeLabel = count == 1 ? type.label.toLowerCase() : type.pluralLabel;
    summaries.add('$count $typeLabel pending');
  }
  return summaries.join(', ');
}

String todayText() {
  final now = DateTime.now();
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      behavior: SnackBarBehavior.fixed,
      backgroundColor: textDark,
    ),
  );
}

InputDecoration inputStyle(String label, IconData icon,
    {String? errorText, Widget? suffix}) {
  const borderRadius = BorderRadius.all(Radius.circular(12));

  return InputDecoration(
    labelText: label,
    suffixIcon: suffix,
    errorText: errorText,
    prefixIcon: Icon(icon, size: 18),
    filled: true,
    isDense: true,
    fillColor: const Color(0xFFF6F8F6),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: const OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: Color(0xFFE2E9E5)),
    ),
    enabledBorder: const OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: Color(0xFFE2E9E5)),
    ),
    focusedBorder: const OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: primary, width: 1.5),
    ),
    errorBorder: const OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: accentRed),
    ),
    focusedErrorBorder: const OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: accentRed, width: 1.5),
    ),
    labelStyle: const TextStyle(color: textGrey),
  );
}
