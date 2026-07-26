import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/auth_controller.dart';
import '../services/storage_service.dart';
import '../utils/validation_utils.dart';

class OnboardingScreen extends StatefulWidget {
  final int initialPage;
  
  const OnboardingScreen({
    super.key,
    this.initialPage = 0,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _pageController;
  late int _currentPage;
  final _loginFormKey = GlobalKey<FormState>();
  final _signupFormKey = GlobalKey<FormState>();

  final _loginUsernameController = TextEditingController();
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  final _signupUsernameController = TextEditingController();
  final _signupEmailController = TextEditingController();
  final _signupPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureLoginPassword = true;
  bool _obscureSignupPassword = true;
  bool _obscureConfirmPassword = true;
  bool _showLoginForm = false;
  bool _showSignupForm = false;
  int _signupFormVersion = 0;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
    _pageController = PageController(initialPage: widget.initialPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _loginUsernameController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _signupUsernameController.dispose();
    _signupEmailController.dispose();
    _signupPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _signupPasswordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  void _clearLoginFields() {
    _loginUsernameController.clear();
    _loginEmailController.clear();
    _loginPasswordController.clear();
    _loginFormKey.currentState?.reset();
  }

  void _clearSignupFields() {
    _signupUsernameController.clear();
    _signupEmailController.clear();
    _signupPasswordController.clear();
    _confirmPasswordController.clear();
    _signupFormKey.currentState?.reset();
  }

  void _openLoginForm() {
    _clearLoginFields();
    setState(() {
      _showLoginForm = true;
      _showSignupForm = false;
    });
  }

  void _openSignupForm() {
    _clearSignupFields();
    setState(() {
      _signupFormVersion++;
      _showSignupForm = true;
      _showLoginForm = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _clearSignupFields();
    });
  }

  Future<void> _handleSignUp(AuthController controller) async {
    if (!_signupFormKey.currentState!.validate()) return;

    try {
      await controller.signUp(
        name: _signupUsernameController.text.trim(),
        email: _signupEmailController.text.trim(),
        password: _signupPasswordController.text,
      );

      await StorageService.saveLastEmail(_signupEmailController.text.trim());
      await StorageService.setOnboardingSeen(true);

      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(controller.errorMessage ?? 'Sign up failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleLogin(AuthController controller) async {
    if (!_loginFormKey.currentState!.validate()) return;

    try {
      await controller.login(
        email: _loginEmailController.text.trim(),
        password: _loginPasswordController.text,
        name: _loginUsernameController.text.trim(),
      );

      await StorageService.saveLastEmail(_loginEmailController.text.trim());
      await StorageService.setOnboardingSeen(true);

      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(controller.errorMessage ?? 'Login failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _nextPage() {
    if (_currentPage < 3) {
      final nextPageIndex = _currentPage + 1;
      
      // Përditëso _currentPage
      setState(() {
        _currentPage = nextPageIndex;
      });
      
      // Përdor addPostFrameCallback për të siguruar që setState përfundon para jumpToPage
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(nextPageIndex);
        }
      });
    } else {
      // Nëse jemi në faqen e 4-të, shko te auth
      _goToAuth();
    }
  }

  Future<void> _goToAuth() async {
    await StorageService.setOnboardingSeen(true);
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Skip button (vetëm nëse nuk jemi në faqen e 4-të)
            if (_currentPage < 3)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _goToAuth,
                    child: const Text(
                      'Skip',
                      style: TextStyle(
                        decoration: TextDecoration.underline,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            
            // PageView me katër faqe
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(), // Parandalon scroll manual
                onPageChanged: (index) {
                  // Përditëso _currentPage kur faqja ndryshon
                  if (mounted) {
                    setState(() {
                      _currentPage = index;
                    });
                  }
                },
                children: [
                  // Faqja e parë (index 0) - Welcome to Student Planner
                  _buildWelcomePage(),
                  
                  // Faqja e dytë (index 1) - Say Goodbye To / Say Hello To
                  _buildGoodbyeHelloPage(),
                  
                  // Faqja e tretë (index 2) - Using it is easy, just
                  _buildInstructionsPage(),
                  
                  // Faqja e katërt (index 3) - Login Options (Continue with Email / Sign up with Email)
                  _buildLoginOptionsPage(),
                ],
              ),
            ),
            
            // Next Button (vetëm për faqet 1-3, jo për faqen e 4-të)
            if (_currentPage < 3)
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _nextPage,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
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
              ),
          ],
        ),
      ),
    );
  }

  // Faqja e parë - Welcome to Student Planner
  Widget _buildWelcomePage() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Spacer(),
          
          // Welcome Text
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 32,
              ),
              children: [
                const TextSpan(
                  text: 'Welcome to ',
                  style: TextStyle(
                    color: Colors.black,
                  ),
                ),
                TextSpan(
                  text: 'Student Planner',
                  style: TextStyle(
                    color: const Color(0xFF1E3A5F),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Description Text
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Every student wants to be organized and meet deadlines, but that is easier said than done',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: const Color(0xFF1E3A5F),
                height: 1.5,
                fontSize: 16,
              ),
            ),
          ),
          
          const Spacer(),
        ],
      ),
    );
  }

  // Faqja e dytë - Say Goodbye To / Say Hello To
  Widget _buildGoodbyeHelloPage() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 40),
            
            // "Say Goodbye To"
            Text(
              'Say Goodbye To',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E3A5F),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Lista "Say Goodbye To"
            _buildCheckmarkItem('All-nighters'),
            const SizedBox(height: 16),
            _buildCheckmarkItem('Last minute panics'),
            const SizedBox(height: 16),
            _buildCheckmarkItem('Missed deadlines'),
            
            const SizedBox(height: 48),
            
            // "Say Hello To"
            Text(
              'Say Hello To',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E3A5F),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Lista "Say Hello To"
            _buildCheckmarkItem('Confidence'),
            const SizedBox(height: 16),
            _buildCheckmarkItem('Peace of mind'),
            const SizedBox(height: 16),
            _buildCheckmarkItem('Guilt-free fun'),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Faqja e tretë - Using it is easy, just
  Widget _buildInstructionsPage() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          
          // "Using it is easy, just"
          Text(
            'Using it is easy, just',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E3A5F),
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Lista me checkmarks
          _buildCheckmarkItem('Answer two questions'),
          const SizedBox(height: 16),
          _buildCheckmarkItem('Add tasks and update as you work on them'),
          
          const SizedBox(height: 32),
          
          // "It's that simple!"
          Text(
            "It's that simple!",
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFF6B35),
            ),
          ),
          
          const Spacer(),
        ],
      ),
    );
  }

  // Faqja e katërt - Login Options
  Widget _buildLoginOptionsPage() {
    final authController = context.watch<AuthController>();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: SingleChildScrollView(
        child: Form(
          key: _showSignupForm ? _signupFormKey : _loginFormKey,
          child: Column(
            children: [
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.school,
                    color: const Color(0xFFFF6B35),
                    size: 40,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Student Planner',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFF6B35),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48),
              if (!_showLoginForm && !_showSignupForm) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _openLoginForm,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: const Color(0xFF1E3A5F),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'LogIn',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _openSignupForm,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: const Color(0xFFFF6B35),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'SignUp',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ] else if (_showLoginForm) ...[
                _buildAuthField(
                  controller: _loginUsernameController,
                  label: 'Username',
                  validator: ValidationUtils.validateUsername,
                ),
                const SizedBox(height: 16),
                _buildAuthField(
                  controller: _loginEmailController,
                  label: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  validator: ValidationUtils.validateEmail,
                ),
                const SizedBox(height: 16),
                _buildAuthField(
                  controller: _loginPasswordController,
                  label: 'Password',
                  obscureText: _obscureLoginPassword,
                  validator: ValidationUtils.validatePassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureLoginPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureLoginPassword = !_obscureLoginPassword;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () async {
                      await StorageService.setOnboardingSeen(true);
                      if (mounted) {
                        Navigator.of(context).pushNamed('/forgot-password');
                      }
                    },
                    child: const Text(
                      'Forgot password?',
                      style: TextStyle(
                        color: Color(0xFF1E3A5F),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: authController.isLoading
                        ? null
                        : () => _handleLogin(authController),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: const Color(0xFF1E3A5F),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: authController.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Log in',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _showLoginForm = false;
                    });
                  },
                  child: const Text(
                    'Back',
                    style: TextStyle(
                      color: Color(0xFF1E3A5F),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ] else ...[
                KeyedSubtree(
                  key: ValueKey('signup-$_signupFormVersion'),
                  child: Column(
                    children: [
                      _buildAuthField(
                        controller: _signupUsernameController,
                        label: 'Username',
                        validator: ValidationUtils.validateUsername,
                      ),
                      const SizedBox(height: 16),
                      _buildAuthField(
                        controller: _signupEmailController,
                        label: 'Email',
                        keyboardType: TextInputType.emailAddress,
                        validator: ValidationUtils.validateEmail,
                      ),
                      const SizedBox(height: 16),
                      _buildAuthField(
                        controller: _signupPasswordController,
                        label: 'Password',
                        obscureText: _obscureSignupPassword,
                        validator: ValidationUtils.validatePassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureSignupPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureSignupPassword = !_obscureSignupPassword;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildAuthField(
                        controller: _confirmPasswordController,
                        label: 'Confirm Password',
                        obscureText: _obscureConfirmPassword,
                        validator: _validateConfirmPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword = !_obscureConfirmPassword;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () async {
                      await StorageService.setOnboardingSeen(true);
                      if (mounted) {
                        Navigator.of(context).pushNamed('/forgot-password');
                      }
                    },
                    child: const Text(
                      'Forgot password?',
                      style: TextStyle(
                        color: Color(0xFF1E3A5F),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: authController.isLoading
                        ? null
                        : () => _handleSignUp(authController),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: const Color(0xFFFF6B35),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: authController.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'SignUp',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _showSignupForm = false;
                    });
                  },
                  child: const Text(
                    'Back',
                    style: TextStyle(
                      color: Color(0xFF1E3A5F),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthField({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      autofillHints: const [],
      enableSuggestions: false,
      autocorrect: false,
      style: const TextStyle(color: Colors.black87, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        hintText: label,
        filled: true,
        fillColor: Colors.grey[100],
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
          borderSide: const BorderSide(color: Color(0xFF1E3A5F)),
        ),
        suffixIcon: suffixIcon,
      ),
    );
  }

  // Widget për checkmark item
  Widget _buildCheckmarkItem(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.check_circle,
          color: const Color(0xFFFF6B35),
          size: 24,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: const Color(0xFF1E3A5F),
              fontSize: 16,
            ),
          ),
        ),
      ],
    );
  }
}