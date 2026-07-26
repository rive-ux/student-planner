import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'controllers/auth_controller.dart';
import 'controllers/course_controller.dart';
import 'controllers/task_controller.dart';
import 'controllers/theme_controller.dart';
import 'screens/onboarding_screen.dart';
import 'screens/courses_setup_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/home_screen.dart';
import 'services/auth_repository.dart';
import 'services/notification_service.dart';
import 'services/reminder_service.dart';
import 'services/storage_service.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NotificationService.initialize();
  await ReminderService.initialize();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  final authRepository = SupabaseAuthRepository(Supabase.instance.client);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthController(authRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => CourseController(),
        ),
        ChangeNotifierProvider(
          create: (_) => TaskController(),
        ),
        ChangeNotifierProvider(
          create: (_) => ThemeController(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = context.watch<ThemeController>();

    return MaterialApp(
      title: 'Student Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeController.themeMode,
      home: const _AppGate(),
      routes: {
        '/auth': (context) => const _AuthGate(),
        '/courses-setup': (context) => const CoursesSetupScreen(),
        '/forgot-password': (context) => const ForgotPasswordScreen(),
        '/home': (context) => const HomeScreen(),
      },
    );
  }
}

class _AppGate extends StatefulWidget {
  const _AppGate();

  @override
  State<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<_AppGate> {
  bool _isChecking = true;
  bool _hasSeenOnboarding = false;

  @override
  void initState() {
    super.initState();
    _checkOnboarding();
  }

  Future<void> _checkOnboarding() async {
    final hasSeen = await StorageService.hasSeenOnboarding();
    if (mounted) {
      setState(() {
        _hasSeenOnboarding = hasSeen;
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_hasSeenOnboarding) {
      return const OnboardingScreen();
    }

    return const _AuthGate();
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _loadingUserData = false;
  String? _loadedForUserId;

  Future<void> _loadUserData(String userId) async {
    if (_loadingUserData) return;
    setState(() => _loadingUserData = true);

    final courseController = context.read<CourseController>();
    final taskController = context.read<TaskController>();
    final authController = context.read<AuthController>();

    try {
      await Future.wait([
        authController.loadProfile(),
        courseController.load(),
        taskController.loadTasks(),
      ]);
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }

    if (!mounted) return;
    setState(() {
      _loadedForUserId = userId;
      _loadingUserData = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AuthController>();

    if (controller.currentUser == null) {
      if (_loadedForUserId != null || _loadingUserData) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          context.read<CourseController>().clearLocal();
          context.read<TaskController>().clearLocal();
          setState(() {
            _loadedForUserId = null;
            _loadingUserData = false;
          });
        });
      }
      return const OnboardingScreen(initialPage: 3);
    }

    final userId = controller.currentUser!.id;
    if (_loadedForUserId != userId && !_loadingUserData) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _loadUserData(userId);
      });
    }

    if (_loadingUserData || _loadedForUserId != userId) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final hasCourses = context.watch<CourseController>().courses.isNotEmpty;
    if (!hasCourses) {
      return const CoursesSetupScreen();
    }

    return const HomeScreen();
  }
}




