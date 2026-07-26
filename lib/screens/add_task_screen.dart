import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/task_controller.dart';
import '../controllers/course_controller.dart';
import '../models/task.dart';
import '../utils/app_theme.dart';
import '../widgets/app_page_layout.dart';

class AddTaskScreen extends StatefulWidget {
  const AddTaskScreen({super.key});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();

  String? _selectedCourse;
  String? _selectedType;
  DateTime? _selectedDueDate;
  List<String> _courses = [];
  bool _isSaving = false;

  final List<String> _taskTypes = [
    'Reading',
    'Project',
    'Exam',
    'Quiz',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    final courseController = context.read<CourseController>();
    if (courseController.courses.isEmpty) {
      await courseController.load();
    }

    if (mounted) {
      setState(() {
        _courses = courseController.courseNames;
      });
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final theme = Theme.of(context);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: theme,
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        // Keep calendar day only — avoids timezone shifting the date.
        _selectedDueDate =
            DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _saveTask() async {
    if (_isSaving) {
      return;
    }

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all required fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedCourse == null || _selectedCourse!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a course'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedType == null || _selectedType!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a task type'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedDueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a due date'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final taskController = Provider.of<TaskController>(context, listen: false);

      final newTask = StudentTask(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: _selectedCourse!,
        course: _selectedCourse!,
        deadline: _selectedDueDate!,
        status: TaskStatus.pending,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        priority: TaskPriority.medium,
        taskType: _selectedType!,
      );

      await taskController.addTask(newTask);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task saved successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        await Future.delayed(const Duration(milliseconds: 200));
        if (mounted) {
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving task: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration(BuildContext context, {String? hintText}) {
    final theme = Theme.of(context);
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: theme.textTheme.bodyMedium?.color),
      suffixIcon: Icon(
        Icons.arrow_drop_down,
        color: theme.colorScheme.onSurface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.w500,
    );
    final fieldStyle = TextStyle(color: theme.colorScheme.onSurface);

    return AppPageLayout(
      title: 'Add Task',
      onBack: () => Navigator.of(context).pop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Course', style: labelStyle),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedCourse,
                dropdownColor: theme.cardColor,
                style: fieldStyle,
                decoration: _fieldDecoration(
                  context,
                  hintText: _courses.isEmpty
                      ? 'No courses available. Please add courses first.'
                      : 'Select Course',
                ),
                items: _courses.isEmpty
                    ? [
                        const DropdownMenuItem(
                          value: null,
                          enabled: false,
                          child: Text(
                            'No courses available. Please add courses first.',
                          ),
                        ),
                      ]
                    : _courses.map((course) {
                        return DropdownMenuItem(
                          value: course,
                          child: Text(course),
                        );
                      }).toList(),
                onChanged: _courses.isEmpty
                    ? null
                    : (value) {
                        setState(() {
                          _selectedCourse = value;
                        });
                      },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a course';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              Text('Type', style: labelStyle),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                dropdownColor: theme.cardColor,
                style: fieldStyle,
                decoration: _fieldDecoration(
                  context,
                  hintText: 'Select Task Type',
                ),
                items: _taskTypes.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedType = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a task type';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              Text('Due Date', style: labelStyle),
              const SizedBox(height: 8),
              InkWell(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    hintText: 'Select Date',
                    hintStyle: TextStyle(color: theme.textTheme.bodyMedium?.color),
                    suffixIcon: Icon(
                      Icons.calendar_today,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  child: Text(
                    _selectedDueDate == null
                        ? 'Select Date'
                        : _formatDate(_selectedDueDate!),
                    style: fieldStyle.copyWith(
                      color: _selectedDueDate == null
                          ? theme.textTheme.bodyMedium?.color
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('Description', style: labelStyle),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                style: fieldStyle,
                decoration: const InputDecoration(
                  hintText: 'Enter description (optional)',
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveTask,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: AppTheme.accentOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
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
