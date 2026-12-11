import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../data.dart';
import '../logbook_store.dart';
import '../widgets/app_card.dart';
import '../widgets/main_navigation_bar.dart';
import 'add_study_task_screen.dart';
import 'dashboard_screen.dart';
import 'finance_screen.dart';
import 'study_task_detail_screen.dart';

class StudyLogPage extends StatefulWidget {
  final String userName;
  final LogbookStore store;

  const StudyLogPage({
    super.key,
    required this.store,
    this.userName = 'there',
  });

  @override
  State<StudyLogPage> createState() => _StudyLogPageState();
}

class _StudyLogPageState extends State<StudyLogPage> {
  final courseController = TextEditingController();

  Future<void> addTask() async {
    final task = await Navigator.push<StudyTask>(
      context,
      MaterialPageRoute(
        builder: (context) => AddStudyTaskPage(store: widget.store),
      ),
    );
    if (!mounted || task == null) return;
    try {
      await widget.store.addStudyTask(task);
      if (mounted) showMessage(context, 'Study task added');
    } on FirebaseException {
      if (mounted) showMessage(context, 'Could not save the study task.');
    }
  }

  Future<void> addCourse() async {
    final name = courseController.text.trim();
    if (name.isEmpty) {
      showMessage(context, 'Please enter a course name');
      return;
    }

    try {
      await widget.store.addCourse(name);
      courseController.clear();
      if (mounted) showMessage(context, 'Course added');
    } on FirebaseException {
      if (mounted) showMessage(context, 'Could not save the course.');
    }
  }

  Future<void> removeTask(StudyTask task) async {
    try {
      await widget.store.deleteStudyTask(task);
      if (mounted) showMessage(context, 'Study task deleted');
    } on FirebaseException {
      if (mounted) showMessage(context, 'Could not delete the study task.');
    }
  }

  Future<void> removeCourse(Course course) async {
    try {
      await widget.store.deleteCourse(course);
      if (mounted) showMessage(context, 'Course deleted');
    } on FirebaseException {
      if (mounted) showMessage(context, 'Could not delete the course.');
    }
  }

  Future<void> openTask(StudyTask task) async {
    final updatedTask = await Navigator.push<StudyTask>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            StudyTaskDetailPage(task: task, store: widget.store),
      ),
    );
    if (!mounted || updatedTask == null) return;
    try {
      await widget.store.updateStudyTask(updatedTask);
      if (mounted) showMessage(context, 'Study task updated');
    } on FirebaseException {
      if (mounted) showMessage(context, 'Could not update the study task.');
    }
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
    } else if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => FinanceLogPage(
                  userName: widget.userName,
                  store: widget.store,
                )),
      );
    }
  }

  @override
  void dispose() {
    courseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar:
          MainNavigationBar(selectedIndex: 2, onTap: navigateTo),
      appBar: AppBar(
        title: const Text('Study log'),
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
          final studyTasks = widget.store.studyTasks;
          final courses = widget.store.courses;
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
                  'Total study hours',
                  style: TextStyle(
                    color: textGrey,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.store.studyHours.toStringAsFixed(1),
                  style: const TextStyle(
                    color: textDark,
                    fontSize: 36,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${pendingTasks(studyTasks)} tasks pending',
                  style: const TextStyle(color: textGrey, fontSize: 12),
                ),
                const SizedBox(height: 20),
                const SectionTitle('Assignments and tasks'),
                const SizedBox(height: 9),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: studyTasks.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No study tasks yet.',
                              style: TextStyle(color: textGrey)),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: studyTasks.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final task = studyTasks[index];
                            bool done = task.done;
                            double hours = task.hours;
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
                                      if (value == null || value == task.done) {
                                        return;
                                      }
                                      try {
                                        await widget.store.setStudyTaskDone(
                                          task,
                                          value,
                                        );
                                      } on FirebaseException {
                                        if (context.mounted) {
                                          showMessage(
                                            context,
                                            'Could not update the study task.',
                                          );
                                        }
                                      }
                                    },
                                  ),
                                  Expanded(
                                    child: InkWell(
                                      onTap: () => openTask(task),
                                      child: Text(
                                        task.title,
                                        style: TextStyle(
                                          color: done ? textGrey : textDark,
                                          decoration: done
                                              ? TextDecoration.lineThrough
                                              : TextDecoration.none,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${hours.toStringAsFixed(1)} h',
                                    style: const TextStyle(
                                      color: textDark,
                                      fontSize: 12,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove assignment: ${task.title}',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => removeTask(task),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 20),
                const SectionTitle('Add a study task'),
                const SizedBox(height: 9),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: addTask,
                    icon: const Icon(Icons.add),
                    label: const Text('Add study task'),
                  ),
                ),
                const SizedBox(height: 20),
                const SectionTitle('My courses'),
                const SizedBox(height: 9),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: courses.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No courses yet.',
                              style: TextStyle(color: textGrey)),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: courses.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final course = courses[index];
                            final taskSummary =
                                courseTaskSummary(course, studyTasks);
                            final hasPendingWork =
                                taskSummary != 'No pending work';
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Text(
                                    (index + 1).toString().padLeft(2, '0'),
                                    style: const TextStyle(
                                      color: textGrey,
                                      fontSize: 12,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(
                                      course.name,
                                      style: const TextStyle(
                                        color: textDark,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      taskSummary,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        color: hasPendingWork
                                            ? accentRed
                                            : textGrey,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove course: ${course.name}',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => removeCourse(course),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 16),
                const SectionTitle('Add a course'),
                const SizedBox(height: 9),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: courseController,
                        textCapitalization: TextCapitalization.words,
                        decoration: inputStyle('Course name', Icons.menu_book),
                        onSubmitted: (_) => addCourse(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: addCourse,
                        child: const Text('Add'),
                      ),
                    ),
                  ],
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
