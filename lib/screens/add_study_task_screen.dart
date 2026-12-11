import 'package:flutter/material.dart';
import '../data.dart';
import '../logbook_store.dart';

class AddStudyTaskPage extends StatefulWidget {
  final LogbookStore store;
  final StudyTask? initialTask;

  const AddStudyTaskPage({
    super.key,
    required this.store,
    this.initialTask,
  });

  @override
  State<AddStudyTaskPage> createState() => _AddStudyTaskPageState();
}

class _AddStudyTaskPageState extends State<AddStudyTaskPage> {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final hoursController = TextEditingController();
  final descriptionController = TextEditingController();
  Course? selectedCourse;
  StudyTaskType? selectedType;

  @override
  void initState() {
    super.initState();
    final task = widget.initialTask;
    titleController.text = task?.title ?? '';
    hoursController.text = task?.hours.toString() ?? '';
    descriptionController.text = task?.description ?? '';
    final matchingCourses =
        widget.store.courses.where((course) => course.name == task?.course);
    if (matchingCourses.isNotEmpty) selectedCourse = matchingCourses.first;
    selectedType = task?.type;
  }

  void saveTask() {
    if (!formKey.currentState!.validate()) return;
    final course = selectedCourse;
    final type = selectedType;
    if (course == null || type == null) return;

    Navigator.pop(
      context,
      StudyTask(
        id: widget.initialTask?.id,
        title: titleController.text.trim(),
        hours: double.parse(hoursController.text.trim()),
        course: course.name,
        type: type,
        description: descriptionController.text.trim(),
        done: widget.initialTask?.done ?? false,
      ),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    hoursController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialTask == null ? 'Add a study task' : 'Edit study task',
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
                decoration: inputStyle('Task title', Icons.edit_note),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a task title'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: hoursController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: inputStyle('Study hours', Icons.schedule),
                validator: (value) {
                  final hours = double.tryParse(value?.trim() ?? '');
                  if (hours == null || !hours.isFinite || hours <= 0) {
                    return 'Enter a valid positive number of hours';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: descriptionController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 200,
                decoration: inputStyle('Description (optional)', Icons.notes),
                validator: (value) {
                  if ((value?.trim().length ?? 0) > 200) {
                    return 'Description must be 200 characters or fewer';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<Course>(
                initialValue: selectedCourse,
                isExpanded: true,
                decoration: inputStyle('Course', Icons.menu_book),
                hint: Text(
                  widget.store.courses.isEmpty
                      ? 'No courses available'
                      : 'Select a course',
                ),
                items: widget.store.courses
                    .map(
                      (course) => DropdownMenuItem<Course>(
                        key: ValueKey<Course>(course),
                        value: course,
                        child: Text(
                          course.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: widget.store.courses.isEmpty
                    ? null
                    : (course) => setState(() => selectedCourse = course),
                validator: (course) {
                  if (course != null) return null;
                  return widget.store.courses.isEmpty
                      ? 'Add a course in Study log before creating a task'
                      : 'Please select a course';
                },
              ),
              if (widget.store.courses.isEmpty) ...[
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Add a course from Study log before creating a task.',
                    style: TextStyle(color: textGrey, fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              DropdownButtonFormField<StudyTaskType>(
                initialValue: selectedType,
                isExpanded: true,
                decoration: inputStyle('Task type', Icons.assignment_outlined),
                hint: const Text('Select a task type'),
                items: StudyTaskType.values
                    .map(
                      (type) => DropdownMenuItem<StudyTaskType>(
                        key: ValueKey<StudyTaskType>(type),
                        value: type,
                        child: Text(type.label),
                      ),
                    )
                    .toList(),
                onChanged: (type) => setState(() => selectedType = type),
                validator: (type) =>
                    type == null ? 'Please select a task type' : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saveTask,
                  child: Text(
                    widget.initialTask == null ? 'Save task' : 'Update task',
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
