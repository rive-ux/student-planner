import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/auth_controller.dart';
import '../controllers/course_controller.dart';
import 'study_hours_screen.dart';

class CoursesSetupScreen extends StatefulWidget {
  const CoursesSetupScreen({super.key});

  @override
  State<CoursesSetupScreen> createState() => _CoursesSetupScreenState();
}

class _CoursesSetupScreenState extends State<CoursesSetupScreen> {
  final List<TextEditingController> _courseControllers = [];
  final int _currentQuestion = 1;
  final int _totalQuestions = 2;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    final courseController = context.read<CourseController>();
    await courseController.load();

    if (!mounted) return;

    setState(() {
      _courseControllers.clear();
      if (courseController.courseNames.isNotEmpty) {
        for (final course in courseController.courseNames) {
          _courseControllers.add(TextEditingController(text: course));
        }
      } else {
        for (int i = 0; i < 5; i++) {
          _courseControllers.add(TextEditingController());
        }
      }
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    for (var controller in _courseControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addCourseField() {
    setState(() {
      _courseControllers.add(TextEditingController());
    });
  }

  void _removeCourseField(int index) {
    if (_courseControllers.length > 1) {
      setState(() {
        _courseControllers[index].dispose();
        _courseControllers.removeAt(index);
      });
    }
  }

  Future<void> _saveCourses() async {
    final authController = Provider.of<AuthController>(context, listen: false);
    final user = authController.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User not found. Please login again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final courses = _courseControllers
        .map((controller) => controller.text.trim())
        .where((course) => course.isNotEmpty)
        .toList();

    if (courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one course'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      await context.read<CourseController>().replaceAll(courses);

      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const StudyHoursScreen(),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving courses: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.grey[100],
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Question indicator
              Text(
                'Question $_currentQuestion/$_totalQuestions',
                style: TextStyle(
                  color: const Color(0xFF1E3A5F),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Question title
              Text(
                'What are your courses?',
                style: TextStyle(
                  color: const Color(0xFFFF6B35),
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Course input fields
              Expanded(
                child: ListView.builder(
                  itemCount: _courseControllers.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _courseControllers[index],
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 16,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Course ${index + 1}',
                                filled: true,
                                fillColor: Colors.grey[200],
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFFF6B35),
                                    width: 2,
                                  ),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Remove button
                          IconButton(
                            icon: Icon(
                              Icons.close,
                              color: const Color(0xFFFF6B35),
                            ),
                            onPressed: () => _removeCourseField(index),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              
              // Add New button
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.grey[400]!,
                    style: BorderStyle.solid,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _addCourseField,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add,
                            color: Colors.grey[700],
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Add New',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Next button
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: _saveCourses,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    backgroundColor: const Color(0xFF1E3A5F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Next >',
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