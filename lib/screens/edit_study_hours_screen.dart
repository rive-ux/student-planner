import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../services/study_data_service.dart';
import '../utils/app_theme.dart';
import '../utils/study_hours_options.dart';
import '../widgets/app_page_layout.dart';

class EditStudyHoursScreen extends StatefulWidget {
  const EditStudyHoursScreen({super.key});

  @override
  State<EditStudyHoursScreen> createState() => _EditStudyHoursScreenState();
}

class _EditStudyHoursScreenState extends State<EditStudyHoursScreen> {
  final List<String> _days = const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  List<String> _selectedHours = List.filled(7, '0');
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadStudyHours();
  }

  Future<void> _loadStudyHours() async {
    final authController = Provider.of<AuthController>(context, listen: false);
    if (authController.currentUser == null) return;

    final savedHours = await StudyDataService().loadPlannedHours();

    if (!mounted) return;
    setState(() {
      _selectedHours = List.generate(_days.length, (index) {
        if (index < savedHours.length) {
          return StudyHoursOptions.normalize(savedHours[index]);
        }
        return '0';
      });
    });
  }

  Future<void> _saveStudyHours() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final authController =
          Provider.of<AuthController>(context, listen: false);
      if (authController.currentUser == null) {
        throw Exception('Please sign in again.');
      }

      await StudyDataService().savePlannedHours(_selectedHours);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Study hours saved successfully.'),
            backgroundColor: Color(0xFF1E3A5F),
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppPageLayout(
      title: 'Weekly Study Hours',
      onBack: () => Navigator.of(context).pop(),
      floatingActionButton: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton(
            onPressed: _isLoading ? null : _saveStudyHours,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              backgroundColor: AppTheme.headerBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isLoading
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
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Question 2/2',
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  TextSpan(
                    text: 'How many hours do you ',
                    style: TextStyle(color: theme.colorScheme.onSurface),
                  ),
                  const TextSpan(
                    text: 'typically plan to study?',
                    style: TextStyle(color: AppTheme.accentOrange),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'These are just estimates and may be adjusted later in calendar or settings',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 32),
            Expanded(
              child: ListView.builder(
                itemCount: _days.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20.0),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            _days[index],
                            style: const TextStyle(
                              color: AppTheme.accentOrange,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedHours[index],
                            decoration: const InputDecoration(
                              hintText: 'Select hours',
                            ),
                            items: StudyHoursOptions.values
                                .map(
                                  (hours) => DropdownMenuItem(
                                    value: hours,
                                    child: Text(
                                      StudyHoursOptions.labelFor(hours),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                _selectedHours[index] = value;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
