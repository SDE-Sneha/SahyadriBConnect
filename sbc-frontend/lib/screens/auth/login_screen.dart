
import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter/material.dart';

import '../home/home_screen.dart';
import '../../theme/app_theme.dart';
import '../../services/auth_service.dart';
import 'create_account_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  final AuthService? authService;

  const LoginScreen({
    super.key,
    this.authService,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  late final AuthService authService;

  bool obscurePassword = true;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();

    authService = widget.authService ?? AuthService();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ================================================================
  // EMAIL VALIDATION
  // ================================================================

  String? validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Please enter your email';
    }

    final emailRegex = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    );

    if (!emailRegex.hasMatch(email)) {
      return 'Please enter a valid email';
    }

    return null;
  }

  // ================================================================
  // PASSWORD VALIDATION
  // ================================================================

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }

    return null;
  }

  // ================================================================
  // DISPLAY ERROR MESSAGE
  // ================================================================

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // ================================================================
  // LOGIN
  // ================================================================

  Future<void> login() async {
    // Prevent duplicate login requests.
    if (isLoading) return;

    // Validate inputs before calling Cognito.
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    // Dismiss the keyboard.
    FocusScope.of(context).unfocus();

    setState(() {
      isLoading = true;
    });

    try {
      final isSignedIn = await authService.signIn(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (!mounted) return;

      if (isSignedIn) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const HomeScreen(),
          ),
        );
      } else {
        showMessage(
          'Additional authentication is required.',
        );
      }
    } on AuthException catch (e) {
      if (!mounted) return;

      showMessage(e.message);
    } catch (e) {
      safePrint('LOGIN - UNEXPECTED ERROR: $e');

      if (!mounted) return;

      showMessage(
        'Unable to sign in. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // ================================================================
  // BUILD LOGIN SCREEN
  // ================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 32,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 440,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: [
                    // ==============================================
                    // LOGO
                    // ==============================================

                    Container(
                      width: 90,
                      height: 90,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(
                          alpha: 0.08,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        size: 48,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ==============================================
                    // APPLICATION NAME
                    // ==============================================

                    const Text(
                      'Sahyadri BConnect',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Connect with local businesses',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 42),

                    // ==============================================
                    // WELCOME MESSAGE
                    // ==============================================

                    const Text(
                      'Welcome',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Sign in to continue to BConnect',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 26),

                    // ==============================================
                    // EMAIL FIELD
                    // ==============================================

                    TextFormField(
                      key: const Key('emailField'),
                      controller: emailController,
                      keyboardType:
                          TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      enabled: !isLoading,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        hintText: 'Enter your email',
                        prefixIcon: Icon(
                          Icons.email_outlined,
                        ),
                      ),
                      validator: validateEmail,
                    ),

                    const SizedBox(height: 16),

                    // ==============================================
                    // PASSWORD FIELD
                    // ==============================================

                    TextFormField(
                      key: const Key('passwordField'),
                      controller: passwordController,
                      obscureText: obscurePassword,
                      enabled: !isLoading,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        login();
                      },
                      decoration: InputDecoration(
                        labelText: 'Password',
                        hintText: 'Enter your password',
                        prefixIcon: const Icon(
                          Icons.lock_outline,
                        ),
                        suffixIcon: IconButton(
                          key: const Key(
                            'passwordVisibilityButton',
                          ),
                          tooltip: obscurePassword
                              ? 'Show password'
                              : 'Hide password',
                          onPressed: isLoading
                              ? null
                              : () {
                                  setState(() {
                                    obscurePassword =
                                        !obscurePassword;
                                  });
                                },
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: validatePassword,
                    ),

                    const SizedBox(height: 10),

                    // ==============================================
                    // FORGOT PASSWORD
                    // ==============================================

                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const Key(
                          'forgotPasswordButton',
                        ),
                        onPressed: isLoading
                            ? null
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const ForgotPasswordScreen(),
                                  ),
                                );
                              },
                        child: const Text(
                          'Forgot Password?',
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ==============================================
                    // LOGIN BUTTON
                    // ==============================================

                    ElevatedButton(
                      key: const Key('loginButton'),
                      onPressed: isLoading ? null : login,
                      child: isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                key: Key(
                                  'loginLoadingIndicator',
                                ),
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'LOGIN',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                    ),

                    const SizedBox(height: 28),

                    // ==============================================
                    // DIVIDER
                    // ==============================================

                    Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: Colors.grey.shade300,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          child: Text(
                            'OR',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Divider(
                            color: Colors.grey.shade300,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 26),

                    // ==============================================
                    // CREATE ACCOUNT BUTTON
                    // ==============================================

                    OutlinedButton.icon(
                      key: const Key('createAccountButton'),
                      onPressed: isLoading
                          ? null
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const CreateAccountScreen(),
                                ),
                              );
                            },
                      icon: const Icon(
                        Icons.person_add_outlined,
                      ),
                      label: const Text(
                        'CREATE ACCOUNT',
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(
                          double.infinity,
                          52,
                        ),
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.primary,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(14),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    // ==============================================
                    // FOOTER
                    // ==============================================

                    const Text(
                      'Discover • Connect • Grow',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
