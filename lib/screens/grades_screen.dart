import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/course_controller.dart';
import '../models/grade_entry.dart';
import '../services/grade_service.dart';
import '../services/storage_service.dart';
import '../utils/app_theme.dart';
import '../widgets/app_page_layout.dart';

class GradesScreen extends StatefulWidget {
  const GradesScreen({super.key});

  @override
  State<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends State<GradesScreen> {
  final _gradeService = GradeService();
  List<GradeEntry> _grades = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthController>();
    final user = auth.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    await context.read<CourseController>().load();

    try {
      var grades = await _gradeService.load();

      // One-time migrate from local storage if Supabase is empty.
      if (grades.isEmpty) {
        final local = await StorageService.loadGrades(user.email);
        final completeLocal = local.where((g) => g.isComplete).toList();
        if (completeLocal.isNotEmpty) {
          final migrated = <GradeEntry>[];
          for (final entry in completeLocal) {
            migrated.add(
              await _gradeService.create(
                courseName: entry.courseName,
                assignmentType: entry.assignmentType,
                grade: entry.grade,
              ),
            );
          }
          grades = migrated;
          await StorageService.saveGrades(user.email, []);
        }
      }

      if (!mounted) return;
      setState(() {
        _grades = grades;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load grades: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _addRow() async {
    final entry = GradeEntry(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      courseName: '',
      assignmentType: '',
      grade: 0,
    );

    setState(() => _grades = [..._grades, entry]);
  }

  Future<void> _updateRow(int index, GradeEntry updated) async {
    setState(() {
      _grades = [..._grades]..[index] = updated;
    });

    if (!updated.isComplete) return;

    try {
      if (updated.isDraft) {
        final created = await _gradeService.create(
          courseName: updated.courseName,
          assignmentType: updated.assignmentType,
          grade: updated.grade,
        );
        if (!mounted) return;
        setState(() {
          _grades = [..._grades]..[index] = created;
        });
      } else {
        final saved = await _gradeService.update(updated);
        if (!mounted) return;
        setState(() {
          _grades = [..._grades]..[index] = saved;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save grade: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteRow(int index) async {
    final entry = _grades[index];
    setState(() {
      _grades = [..._grades]..removeAt(index);
    });

    if (entry.isDraft) return;

    try {
      await _gradeService.delete(entry.id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete grade: $e'),
          backgroundColor: Colors.red,
        ),
      );
      await _load();
    }
  }

  List<GradeEntry> get _completedGrades =>
      _grades.where((g) => g.isComplete).toList();

  double? get _gpa {
    final completed = _completedGrades;
    if (completed.isEmpty) return null;
    final sum = completed.fold<int>(0, (total, g) => total + g.grade);
    return sum / completed.length;
  }

  Map<int, double> get _averages {
    final completed = _completedGrades;
    if (completed.isEmpty) {
      return {for (final g in GradeEntry.gradeValues) g: 0.0};
    }

    final totals = {for (final g in GradeEntry.gradeValues) g: 0};
    for (final entry in completed) {
      if (totals.containsKey(entry.grade)) {
        totals[entry.grade] = totals[entry.grade]! + 1;
      }
    }

    final count = completed.length;
    return {
      for (final g in GradeEntry.gradeValues) g: (totals[g]! / count) * 100,
    };
  }

  @override
  Widget build(BuildContext context) {
    final courses = context.watch<CourseController>().courseNames;
    final averages = _averages;

    return AppPageLayout(
      title: 'Grades',
      onBack: () => Navigator.of(context).pop(),
      floatingActionButton: FloatingActionButton(
        onPressed: _addRow,
        backgroundColor: AppTheme.accentOrange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Grades',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.headerBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 28,
                        ),
                  ),
                  const SizedBox(height: 16),
                  if (courses.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.accentOrange),
                      ),
                      child: const Text(
                        'Add courses first from Settings → Courses, then add grades here.',
                        style: TextStyle(color: AppTheme.headerBlue),
                      ),
                    )
                  else if (_grades.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'No grades yet. Tap + to add one.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.headerBlue),
                      ),
                    )
                  else
                    _buildGradesTable(courses),
                  const SizedBox(height: 32),
                  Text(
                    'Grade Averages',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.headerBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                  ),
                  const SizedBox(height: 16),
                  _buildAveragesTable(averages),
                  const SizedBox(height: 16),
                  _buildGpaRow(),
                ],
              ),
            ),
    );
  }

  Widget _buildGradesTable(List<String> courses) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8EEF5),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'Course',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.headerBlue,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Assignment',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.headerBlue,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Grade',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.headerBlue,
                    ),
                  ),
                ),
                SizedBox(width: 40),
              ],
            ),
          ),
          ...List.generate(_grades.length, (index) {
            final entry = _grades[index];
            final courseOptions = {
              ...courses,
              if (entry.courseName.isNotEmpty) entry.courseName,
            }.toList();

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      initialValue: entry.courseName.isNotEmpty &&
                              courseOptions.contains(entry.courseName)
                          ? entry.courseName
                          : null,
                      hint: const Text('Select'),
                      isExpanded: true,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(),
                      ),
                      items: courseOptions
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        _updateRow(
                          index,
                          entry.copyWith(courseName: value),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      initialValue: GradeEntry.assignmentTypes
                              .contains(entry.assignmentType)
                          ? entry.assignmentType
                          : null,
                      hint: const Text('Select'),
                      isExpanded: true,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(),
                      ),
                      items: GradeEntry.assignmentTypes
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        _updateRow(
                          index,
                          entry.copyWith(assignmentType: value),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      initialValue: GradeEntry.gradeValues.contains(entry.grade)
                          ? entry.grade
                          : null,
                      hint: const Text('-'),
                      isExpanded: true,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(),
                      ),
                      items: GradeEntry.gradeValues
                          .map(
                            (g) => DropdownMenuItem(
                              value: g,
                              child: Text('$g'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        _updateRow(index, entry.copyWith(grade: value));
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _deleteRow(index),
                    tooltip: 'Delete',
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAveragesTable(Map<int, double> averages) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: GradeEntry.gradeValues.map((grade) {
          final percent = averages[grade] ?? 0;
          final isFirst = grade == GradeEntry.gradeValues.first;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: isFirst
                  ? null
                  : Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$grade',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.headerBlue,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  '${percent.toStringAsFixed(percent % 1 == 0 ? 0 : 1)}%',
                  style: const TextStyle(
                    color: AppTheme.headerBlue,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGpaRow() {
    final gpa = _gpa;
    final display = gpa == null
        ? '-'
        : (gpa % 1 == 0 ? gpa.toStringAsFixed(0) : gpa.toStringAsFixed(2));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEF5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'GPA',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.headerBlue,
                fontSize: 18,
              ),
            ),
          ),
          Text(
            display,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.accentOrange,
              fontSize: 20,
            ),
          ),
        ],
      ),
    );
  }
}
