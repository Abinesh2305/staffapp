import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import 'forgot_password_screen.dart';
import 'school_selection_screen.dart';
import '../main.dart'; // For MainNavigationScreen

class LoginScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLanguage;

  const LoginScreen({
    super.key,
    required this.onToggleTheme,
    required this.onToggleLanguage,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final AuthService _authService = AuthService();

  bool isPasswordVisible = false;
  bool rememberMe = false;
  bool isLoading = false;

  // =====================================================
  // INIT
  // =====================================================

  @override
  void initState() {
    super.initState();

    final box = Hive.box('settings');

    // ✅ Load saved email only (security)
    emailController.text = box.get('saved_email', defaultValue: '');

    rememberMe = emailController.text.isNotEmpty;
  }

  // =====================================================
  // LOGIN HANDLER
  // =====================================================

  Future<void> _login() async {
    if (isLoading) return; // ✅ Prevent double tap

    final t = AppLocalizations.of(context)!;

    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    // Validate
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.emptyFieldError)),
      );
      return;
    }

    setState(() => isLoading = true);

    final response = await _authService.login(
      identifier: email,
      password: password,
    );

    if (!mounted) return;

    setState(() => isLoading = false);

    // ================= LOGIN FAILED =================
    if (response['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? t.loginFailed)),
      );
      return;
    }

    // ================= REMEMBER ME =================
    final box = Hive.box('settings');

    if (rememberMe) {
      await box.put('saved_email', email);
    } else {
      await box.delete('saved_email');
    }

    // ================= MULTI SCHOOL =================
    if (response['requiresSchoolSelection'] == true) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SchoolSelectionScreen(
            schools: response['schools'],
            loginChallengeToken: response['loginChallengeToken'],
            onToggleTheme: widget.onToggleTheme,
            onToggleLanguage: widget.onToggleLanguage,
          ),
        ),
      );
      return;
    }

    // ================= SINGLE SCHOOL =================
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainNavigationScreen(
          onToggleTheme: widget.onToggleTheme,
          onToggleLanguage: widget.onToggleLanguage,
        ),
      ),
    );
  }

  // =====================================================
  // UI
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ================= LOGO =================
                Image.asset(
                  'assets/clasteq-logo.jpg',
                  height: 80,
                ),

                const SizedBox(height: 20),

                // ================= TITLE =================
                Text(
                  t.signInTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  t.signInSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurface.withOpacity(0.6),
                  ),
                ),

                const SizedBox(height: 35),

                // ================= MOBILE =================
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: t.mobileLabel,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ================= PASSWORD =================
                TextField(
                  controller: passwordController,
                  obscureText: !isPasswordVisible,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _login(), // ✅ Enter to login
                  decoration: InputDecoration(
                    labelText: t.passwordLabel,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        isPasswordVisible
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          isPasswordVisible = !isPasswordVisible;
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // ================= REMEMBER + FORGOT =================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: rememberMe,
                          onChanged: (value) {
                            setState(() {
                              rememberMe = value ?? false;
                            });
                          },
                        ),
                        Text(
                          t.rememberMe,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ForgotPasswordScreen(),
                          ),
                        );
                      },
                      child: Text(t.forgotPassword),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // ================= LOGIN BUTTON =================
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            t.nextButton,
                            style: const TextStyle(fontSize: 16),
                          ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // DISPOSE
  // =====================================================

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
