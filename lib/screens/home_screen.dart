import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../controllers/auth_controller.dart';
import '../controllers/course_controller.dart';
import '../controllers/task_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/task.dart';
import '../utils/app_theme.dart';
import '../services/storage_service.dart';
import '../services/study_data_service.dart';
import '../widgets/profile_avatar.dart';
import 'courses_screen.dart';
import 'edit_study_hours_screen.dart';
import 'add_task_screen.dart';
import 'grades_screen.dart';
import 'onboarding_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';
import '../services/platform_notifications/platform_notifications.dart';

enum ViewType { tasks, calendar }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double _totalStudyHours = 0.0;
  ViewType _currentView = ViewType.tasks;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  String? _profilePhotoBase64;
  String? _fieldOfStudy;
  bool _notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadStudyHours();
    _loadProfileData();
    _loadNotificationSetting();
  }

  Future<void> _loadNotificationSetting() async {
    final enabled = await StorageService.areNotificationsEnabled();
    if (!mounted) return;
    setState(() => _notificationsEnabled = enabled);
  }

  Future<void> _toggleNotifications(bool value) async {
    if (value && PlatformNotifications.isSupported) {
      final granted = await PlatformNotifications.requestPermission();
      if (!granted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please allow notifications in your browser.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    await StorageService.setNotificationsEnabled(value);
    if (!mounted) return;
    setState(() => _notificationsEnabled = value);
  }

  Future<void> _loadProfileData() async {
    final authController = Provider.of<AuthController>(context, listen: false);
    final user = authController.currentUser;
    if (user == null) return;

    await authController.loadProfile();
    if (!mounted) return;
    setState(() {
      _profilePhotoBase64 = authController.profile?.profilePhoto;
      _fieldOfStudy = authController.profile?.fieldOfStudy;
    });
  }

  Future<void> _loadStudyHours() async {
    final authController = Provider.of<AuthController>(context, listen: false);
    final user = authController.currentUser;
    
    if (user == null) {
      if (mounted) {
        setState(() {
          _totalStudyHours = 0.0;
        });
      }
      return;
    }

    final studyHours = await StudyDataService().loadPlannedHours();

    double total = 0.0;
    for (var hours in studyHours) {
      total += double.tryParse(hours) ?? 0.0;
    }

    if (mounted) {
      setState(() {
        _totalStudyHours = total;
      });
    }
  }

  // Metodë për të rifreskuar orët pasi përdoruesi kthehet nga EditStudyHoursScreen
  Future<void> _refreshStudyHours() async {
    await _loadStudyHours();
  }

  // Metodë për formatimin e orëve të studimit
  String _formatStudyHours(double hours) {
    if (hours <= 0) {
      return '';
    }
    
    if (hours < 1.0) {
      // Nëse është më pak se 1 orë, konverto në minuta
      final minutes = (hours * 60).round();
      return '$minutes minuta';
    } else {
      // Nëse është 1 orë ose më shumë, shfaq me "h"
      // Nëse është numër i plotë, shfaq pa decimal
      if (hours % 1 == 0) {
        return '${hours.toInt()}h';
      } else {
        // Nëse ka decimal, shfaq me 1 decimal
        return '${hours.toStringAsFixed(1)}h';
      }
    }
  }

  Widget _buildHeaderInfoBar({
    required Color headerCardBg,
    required String label,
    Widget? trailing,
    double fontSize = 14,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: headerCardBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  String _formatUpcomingDeadline(TaskController taskController) {
    final upcomingTasks = taskController.tasks
        .where((task) => task.status != TaskStatus.completed)
        .toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));

    if (upcomingTasks.isEmpty) {
      return 'Next Deadline: -';
    }

    final deadline = upcomingTasks.first.deadline;
    return 'Next Deadline: ${deadline.day} ${_getMonthName(deadline.month)}';
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final taskController = context.watch<TaskController>();
    final themeController = context.watch<ThemeController>();
    final theme = Theme.of(context);
    final contentBg = theme.scaffoldBackgroundColor;
    final textColor = theme.colorScheme.onSurface;
    final headerBg = AppTheme.headerBackground(context);
    final headerCardBg = AppTheme.headerCardBackground(context);
    final user = authController.currentUser;

    if (user == null) {
      return const SizedBox.shrink();
    }

    final hasProfilePhoto =
        _profilePhotoBase64 != null && _profilePhotoBase64!.isNotEmpty;
    final hasFieldOfStudy =
        _fieldOfStudy != null && _fieldOfStudy!.trim().isNotEmpty;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompactHeader = screenWidth < 420;
    final titleFontSize = isCompactHeader ? 13.0 : 20.0;
    final profileAvatarSize = isCompactHeader ? 80.0 : 100.0;
    final showProfile = hasProfilePhoto || hasFieldOfStudy;
    final pendingTaskCount = taskController.tasks
        .where((task) => task.status != TaskStatus.completed)
        .length;
    final upcomingDeadlineLabel = _formatUpcomingDeadline(taskController);
    final now = DateTime.now();
    final today = '${_getMonthName(now.month)} ${now.day}, ${now.year}';

    return Scaffold(
      backgroundColor: contentBg,
      drawer: _currentView == ViewType.tasks
          ? _buildMenuDrawer(context, authController, themeController)
          : null,
      body: _currentView == ViewType.calendar
          ? _buildCalendarView()
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(
                    top: 50,
                    left: 12,
                    right: 16,
                    bottom: 30,
                  ),
                  decoration: BoxDecoration(
                    color: headerBg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Builder(
                                      builder: (context) => IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 40,
                                          minHeight: 40,
                                        ),
                                        icon: const Icon(
                                          Icons.menu,
                                          color: Colors.white,
                                        ),
                                        onPressed: () {
                                          Scaffold.of(context).openDrawer();
                                        },
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        'Student Planner',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: titleFontSize,
                                          fontWeight: FontWeight.bold,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: Text(
                                    'Hello ${user.name}',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isCompactHeader ? 24 : 28,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: Text(
                                    'Today is $today',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      fontSize: isCompactHeader ? 14 : 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (showProfile) ...[
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                if (hasProfilePhoto)
                                  ProfileAvatar(
                                    photoBase64: _profilePhotoBase64,
                                    size: profileAvatarSize,
                                  ),
                                if (hasFieldOfStudy) ...[
                                  if (hasProfilePhoto)
                                    const SizedBox(height: 4),
                                  SizedBox(
                                    width: profileAvatarSize + 8,
                                    child: Text(
                                      _fieldOfStudy!.trim(),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.95,
                                        ),
                                        fontSize: isCompactHeader ? 10 : 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                      Column(
                        children: [
                          _buildHeaderInfoBar(
                            headerCardBg: headerCardBg,
                            label: _totalStudyHours > 0
                                ? 'Planned Study Hrs: ${_formatStudyHours(_totalStudyHours)}'
                                : 'Planned Study Hrs:',
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: Color(0xFFFF6B35),
                                size: 20,
                              ),
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const EditStudyHoursScreen(),
                                  ),
                                );
                                _refreshStudyHours();
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildHeaderInfoBar(
                            headerCardBg: headerCardBg,
                            label: 'Pending Task: $pendingTaskCount',
                          ),
                          const SizedBox(height: 8),
                          _buildHeaderInfoBar(
                            headerCardBg: headerCardBg,
                            label: upcomingDeadlineLabel,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    color: contentBg,
                    padding: const EdgeInsets.all(20),
                    child: _buildTasksView(textColor: textColor),
                  ),
                ),
              ],
            ),
      floatingActionButton: _currentView == ViewType.calendar
          ? null
          : FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddTaskScreen()),
                );
              },
              backgroundColor: const Color(0xFFFF6B35),
              child: const Icon(Icons.add, color: Colors.white),
            ),
    );
  }

  Widget _buildTasksView({required Color textColor}) {
    return Consumer<TaskController>(
      builder: (context, taskController, _) {
        final tasks = taskController.tasks
            .where((task) => task.status != TaskStatus.completed)
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tasks',
              style: TextStyle(
                color: textColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: tasks.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 72),
                      child: Column(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Center(
                              child: Image.asset(
                                'assets/images/empty_tasks.png',
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                                isAntiAlias: true,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Every planned hour brings you closer to success.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Add your task now and start building your success story.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textColor.withValues(alpha: 0.85),
                              fontSize: 16,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: tasks.length,
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        return _buildTaskCard(task, taskController);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTaskCard(StudentTask task, TaskController taskController) {
    // Formatoni datën për etiketën
    final dateLabel =
        '${task.deadline.day} ${_getMonthName(task.deadline.month)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date Label (Green badge)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              dateLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Task Card (Green card)
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  // Task Info - me Column për të shfaqur titullin dhe tipin
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Task Title (Lënda)
                        Text(
                          task.title, // Lënda
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        // Task Type (Reading, Project, Exam, etc.)
                        if (task.taskType != null &&
                            task.taskType!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            task.taskType!, // Tipi i task-it
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Checkbox
                  GestureDetector(
                    onTap: () {
                      // Shfaq dialogun e konfirmimit vetëm nëse task-i nuk është completed
                      if (task.status != TaskStatus.completed) {
                        _showCompleteTaskDialog(context, task, taskController);
                      } else {
                        // Nëse është completed, ndrysho direkt në pending
                        taskController.toggleTaskStatus(task.id);
                      }
                    },
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: task.status == TaskStatus.completed
                            ? Colors.white
                            : Colors.transparent,
                        border: Border.all(color: Colors.white, width: 2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: task.status == TaskStatus.completed
                          ? const Icon(
                              Icons.check,
                              color: Colors.green,
                              size: 16,
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Metodë për të shfaqur dialogun e konfirmimit
  void _showCompleteTaskDialog(BuildContext context, StudentTask task, TaskController taskController) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Orange circle with checkmark
                Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFF6B35), // Orange
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // "Are you sure?" text
                const Text(
                  'Are you sure?',
                  style: TextStyle(
                    color: Color(0xFFFF6B35), // Orange
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // "You want to mark the task as complete" text
                const Text(
                  'You want to mark the task as complete',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF1E3A5F), // Dark blue
                    fontSize: 16,
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // Buttons
                Row(
                  children: [
                    // Cancel button
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            color: Color(0xFF1E3A5F), // Dark blue
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(width: 16),
                    
                    // Yes button
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await taskController.toggleTaskStatus(task.id);
                        },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: const Color(0xFFFF6B35), // Orange
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Yes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCalendarView() {
    return Consumer<TaskController>(
      builder: (context, taskController, _) {
        final theme = Theme.of(context);
        final headerBg = AppTheme.headerBackground(context);

        return SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(color: headerBg),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () {
                        setState(() {
                          _currentView = ViewType.tasks;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Calendar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ColoredBox(
                  color: theme.scaffoldBackgroundColor,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const calendarChrome = 78.0;
                      final rowHeight =
                          ((constraints.maxHeight - calendarChrome) / 6)
                              .clamp(34.0, 48.0);
                      final daySize = (rowHeight - 10).clamp(22.0, 32.0);

                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: TableCalendar<StudentTask>(
                          firstDay: DateTime.utc(2020, 1, 1),
                          lastDay: DateTime.utc(2030, 12, 31),
                          focusedDay: _focusedDay,
                          selectedDayPredicate: (day) =>
                              isSameDay(_selectedDay, day),
                          startingDayOfWeek: StartingDayOfWeek.monday,
                          rowHeight: rowHeight,
                          daysOfWeekHeight: 20,
                          calendarStyle: CalendarStyle(
                            cellMargin: const EdgeInsets.all(2),
                            todayDecoration: BoxDecoration(
                              color: const Color(0xFFFF6B35)
                                  .withValues(alpha: 0.5),
                              shape: BoxShape.circle,
                            ),
                            selectedDecoration: const BoxDecoration(
                              color: Color(0xFFFF6B35),
                              shape: BoxShape.circle,
                            ),
                            markersMaxCount: 0,
                          ),
                          calendarBuilders: CalendarBuilders(
                            defaultBuilder: (context, day, focusedDay) =>
                                _buildCalendarDayCell(
                              context,
                              day,
                              taskController,
                              theme: theme,
                              daySize: daySize,
                            ),
                            todayBuilder: (context, day, focusedDay) =>
                                _buildCalendarDayCell(
                              context,
                              day,
                              taskController,
                              theme: theme,
                              isToday: true,
                              daySize: daySize,
                            ),
                            selectedBuilder: (context, day, focusedDay) =>
                                _buildCalendarDayCell(
                              context,
                              day,
                              taskController,
                              theme: theme,
                              isSelected: true,
                              daySize: daySize,
                            ),
                            outsideBuilder: (context, day, focusedDay) =>
                                _buildCalendarDayCell(
                              context,
                              day,
                              taskController,
                              theme: theme,
                              isOutside: true,
                              daySize: daySize,
                            ),
                          ),
                          headerStyle: const HeaderStyle(
                            formatButtonVisible: false,
                            titleCentered: true,
                            headerPadding: EdgeInsets.symmetric(vertical: 8),
                          ),
                          onDaySelected: (selectedDay, focusedDay) {
                            setState(() {
                              _selectedDay = selectedDay;
                              _focusedDay = focusedDay;
                            });
                          },
                          onPageChanged: (focusedDay) {
                            setState(() {
                              _focusedDay = focusedDay;
                            });
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMenuDrawer(
    BuildContext context,
    AuthController authController,
    ThemeController themeController,
  ) {
    return Drawer(
      backgroundColor: AppTheme.headerBackground(context),
      child: SafeArea(
        child: Column(
          children: [
            // Menu Header with title and close button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Settings',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Menu Items
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _buildDarkModeToggle(context, themeController),
                  _buildNotificationToggle(),
                  _buildMenuItem(
                    context,
                    title: 'Profile',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      ).then((_) {
                        if (mounted) {
                          _loadProfileData();
                        }
                      });
                    },
                  ),
                  _buildMenuItem(
                    context,
                    title: 'Courses',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CoursesScreen(),
                        ),
                      );
                    },
                  ),
                  _buildMenuItem(
                    context,
                    title: 'Weekly Study Hours',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditStudyHoursScreen(),
                        ),
                      ).then((_) {
                        if (mounted) {
                          _loadStudyHours();
                        }
                      });
                    },
                  ),
                  _buildMenuItem(
                    context,
                    title: 'Statistics',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StatisticsScreen(),
                        ),
                      );
                    },
                  ),
                  _buildMenuItem(
                    context,
                    title: 'Grades',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const GradesScreen(),
                        ),
                      );
                    },
                  ),
                  _buildMenuItem(
                    context,
                    title: 'Calendar',
                    onTap: () {
                      Navigator.of(context).pop();
                      setState(() {
                        _currentView = ViewType.calendar;
                      });
                    },
                  ),
                  _buildMenuItem(
                    context,
                    title: 'Delete Account',
                    onTap: () {
                      Navigator.of(context).pop();
                      _showDeleteAccountDialog(context);
                    },
                  ),
                  _buildMenuItem(
                    context,
                    title: 'Sign Out',
                    onTap: () {
                      Navigator.of(context).pop();
                      _showSignOutDialog(context);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDarkModeToggle(
    BuildContext context,
    ThemeController themeController,
  ) {
    return ListTile(
      title: const Text(
        'Dark Mode',
        style: TextStyle(color: Colors.white, fontSize: 18),
      ),
      trailing: Switch(
        value: themeController.isDarkMode,
        onChanged: (_) => themeController.toggleTheme(),
      ),
    );
  }

  Widget _buildNotificationToggle() {
    return ListTile(
      title: const Text(
        'Notification',
        style: TextStyle(color: Colors.white, fontSize: 18),
      ),
      trailing: Switch(
        value: _notificationsEnabled,
        onChanged: _toggleNotifications,
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required String title,
    required VoidCallback onTap,
    Color titleColor = Colors.white,
  }) {
    return ListTile(
      title: Text(
        title,
        style: TextStyle(color: titleColor, fontSize: 18),
      ),
      onTap: onTap,
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_forever,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Delete Account',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'This will permanently delete your account and all your data. This action cannot be undone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: Colors.grey),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          Navigator.of(dialogContext).pop();
                          final authController =
                              Provider.of<AuthController>(context, listen: false);
                          final courseController =
                              context.read<CourseController>();
                          final taskController = context.read<TaskController>();
                          await authController.deleteAccount();
                          await courseController.clearLocal();
                          await taskController.clearLocal();
                          await StorageService.setOnboardingSeen(true);
                          await Future.delayed(const Duration(milliseconds: 200));
                          if (context.mounted) {
                            Navigator.of(context, rootNavigator: true)
                                .pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const OnboardingScreen(initialPage: 3),
                              ),
                              (route) => false,
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error deleting account: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF6B35),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Sign Out',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFF6B35),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Are you sure you want to Sign Out?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: Colors.grey),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          Navigator.of(dialogContext).pop();
                          final authController =
                              Provider.of<AuthController>(context, listen: false);
                          final courseController =
                              context.read<CourseController>();
                          final taskController = context.read<TaskController>();
                          await authController.logout();
                          await courseController.clearLocal();
                          await taskController.clearLocal();
                          await StorageService.setOnboardingSeen(true);
                          await Future.delayed(const Duration(milliseconds: 200));
                          if (context.mounted) {
                            Navigator.of(context, rootNavigator: true)
                                .pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const OnboardingScreen(initialPage: 3),
                              ),
                              (route) => false,
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error signing out: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: const Color(0xFFFF6B35),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Sign Out',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'Jan.',
      'Feb.',
      'Mar.',
      'Apr.',
      'May',
      'Jun.',
      'Jul.',
      'Aug.',
      'Sep.',
      'Oct.',
      'Nov.',
      'Dec.',
    ];
    return months[month - 1];
  }

  String _formatTasksTooltip(List<StudentTask> tasks) {
    return tasks
        .map((task) {
          final type =
              task.taskType?.isNotEmpty == true ? task.taskType! : 'Task';
          return '${task.title} ($type)';
        })
        .join('\n');
  }

  Widget? _buildCalendarDayCell(
    BuildContext context,
    DateTime day,
    TaskController taskController, {
    required ThemeData theme,
    bool isToday = false,
    bool isSelected = false,
    bool isOutside = false,
    double daySize = 32,
  }) {
    final tasks = taskController
        .getTasksForDate(day)
        .where((task) => task.status != TaskStatus.completed)
        .toList();
    final hasTasks = tasks.isNotEmpty;

    Color textColor;
    BoxDecoration? decoration;

    if (isSelected) {
      decoration = const BoxDecoration(
        color: Color(0xFFFF6B35),
        shape: BoxShape.circle,
      );
      textColor = Colors.white;
    } else if (isToday) {
      decoration = BoxDecoration(
        color: const Color(0xFFFF6B35).withValues(alpha: 0.5),
        shape: BoxShape.circle,
      );
      textColor = theme.colorScheme.onSurface;
    } else {
      textColor = isOutside
          ? theme.colorScheme.onSurface.withValues(alpha: 0.4)
          : theme.colorScheme.onSurface;
    }

    Widget dayContent = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: daySize,
          height: daySize,
          decoration: decoration,
          alignment: Alignment.center,
          child: Text(
            '${day.day}',
            style: TextStyle(
              color: textColor,
              fontSize: daySize >= 28 ? 14 : 12,
            ),
          ),
        ),
        if (hasTasks)
          Container(
            margin: const EdgeInsets.only(top: 1),
            width: 16,
            height: 2,
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(2),
            ),
          )
        else
          const SizedBox(height: 3),
      ],
    );

    if (!hasTasks) {
      return dayContent;
    }

    return Tooltip(
      message: _formatTasksTooltip(tasks),
      waitDuration: const Duration(milliseconds: 300),
      child: dayContent,
    );
  }
}