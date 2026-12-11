import 'package:flutter/material.dart';
import '../data.dart';
import '../logbook_store.dart';
import 'add_study_task_screen.dart';
import '../widgets/app_card.dart';

class StudyTaskDetailPage extends StatelessWidget {
  final StudyTask task;
  final LogbookStore store;

  const StudyTaskDetailPage({
    super.key,
    required this.task,
    required this.store,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study task details'),
        actions: [
          IconButton(
            tooltip: 'Edit study task',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final updated = await Navigator.push<StudyTask>(
                context,
                MaterialPageRoute(
                  builder: (context) => AddStudyTaskPage(
                    store: store,
                    initialTask: task,
                  ),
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
              Text(task.title,
                  style: const TextStyle(
                      color: textDark,
                      fontSize: 24,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 18),
              _DetailLine(label: 'Course', value: task.course),
              const SizedBox(height: 10),
              _DetailLine(label: 'Task type', value: task.type.label),
              const SizedBox(height: 10),
              _DetailLine(
                  label: 'Study hours',
                  value: '${task.hours.toStringAsFixed(1)} h'),
              const SizedBox(height: 10),
              if (task.description.isNotEmpty) ...[
                _DetailLine(label: 'Description', value: task.description),
                const SizedBox(height: 10),
              ],
              _DetailLine(
                  label: 'Status', value: task.done ? 'Completed' : 'Pending'),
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
