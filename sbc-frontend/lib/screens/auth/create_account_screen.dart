import 'package:flutter/material.dart';
import 'package:amplify_flutter/amplify_flutter.dart';

import '../../theme/app_theme.dart';
import '../../services/auth_service.dart';
import 'login_screen.dart';
import 'confirm_account_screen.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() =>
      _CreateAccountScreenState();
}

class _CreateAccountScreenState
    extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final AuthService _authService = AuthService();

  bool obscurePassword = true;
  bool obscureConfirmPassword = true;
  bool acceptTerms = false;
  bool _isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

Future<void> _createAccount() async {
  if (!_formKey.currentState!.validate()) {
    return;
  }

  if (!acceptTerms) {
    _showMessage(
      'Please accept the terms and conditions.',
    );
    return;
  }

  FocusScope.of(context).unfocus();

  setState(() {
    _isLoading = true;
  });

  try {
    final email = emailController.text.trim();

    final result = await _authService.signUp(
      name: nameController.text.trim(),
      email: email,
      password: passwordController.text,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    if (result.isSignUpComplete) {
      _showMessage(
        'Account created successfully. You can now log in.',
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
      );

      return;
    }

    // Cognito requires email verification.
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConfirmAccountScreen(
          email: email,
        ),
      ),
    );
  } on AuthException catch (e) {
    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    safePrint(
      'Sign-up failed: ${e.message}',
    );

    _showMessage(e.message);
  } catch (e) {
    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    safePrint(
      'Unexpected sign-up error: $e',
    );

    _showMessage(
      'Something went wrong. Please try again.',
    );
  }
}

  // Future<void> _createAccount() async {
  //   // Validate form fields.
  //   if (!_formKey.currentState!.validate()) {
  //     return;
  //   }

  //   // Validate terms.
  //   if (!acceptTerms) {
  //     _showMessage(
  //       'Please accept the terms and conditions.',
  //     );
  //     return;
  //   }

  //   FocusScope.of(context).unfocus();

  //   setState(() {
  //     _isLoading = true;
  //   });

  //   try {
  //     final email = emailController.text.trim();

  //     final result = await _authService.signUp(
  //       name: nameController.text.trim(),
  //       email: email,
  //       password: passwordController.text,
  //     );

  //     if (!mounted) return;

  //     setState(() {
  //       _isLoading = false;
  //     });

  //     // Cognito requires email confirmation.
  //     if (result.nextStep.signUpStep ==
  //         SignUpStep.confirmSignUp) {
  //       Navigator.push(
  //         context,
  //         MaterialPageRoute(
  //           builder: (_) => ConfirmAccountScreen(
  //             email: email,
  //           ),
  //         ),
  //       );
  //       return;
  //     }

  //     // Some Cognito configurations may complete signup
  //     // without requiring confirmation.
  //     _showMessage(
  //       'Account created successfully. You can now log in.',
  //     );

  //     Navigator.pushReplacement(
  //       context,
  //       MaterialPageRoute(
  //         builder: (_) => const LoginScreen(),
  //       ),
  //     );
  //   } on AuthException catch (e) {
  //     if (!mounted) return;

  //     setState(() {
  //       _isLoading = false;
  //     });

  //     _showMessage(e.message);
  //   } catch (e) {
  //     if (!mounted) return;

  //     setState(() {
  //       _isLoading = false;
  //     });

  //     safePrint(
  //       'Unexpected sign-up error: $e',
  //     );

  //     _showMessage(
  //       'Something went wrong. Please try again.',
  //     );
  //   }
  // }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 460,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),

                    const SizedBox(height: 32),

                    _buildTextField(
                      controller: nameController,
                      label: 'Full Name',
                      hint: 'Enter your full name',
                      icon: Icons.person_outline,
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty) {
                          return 'Please enter your name';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _buildTextField(
                      controller: emailController,
                      label: 'Email',
                      hint: 'Enter your email',
                      icon: Icons.email_outlined,
                      keyboardType:
                          TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty) {
                          return 'Please enter your email';
                        }

                        final emailRegex = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        );

                        if (!emailRegex.hasMatch(
                          value.trim(),
                        )) {
                          return 'Please enter a valid email';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _buildPasswordField(
                      controller: passwordController,
                      label: 'Password',
                      hint: 'Create a password',
                      obscureText: obscurePassword,
                      onToggle: () {
                        setState(() {
                          obscurePassword =
                              !obscurePassword;
                        });
                      },
                      validator: (value) {
                        if (value == null ||
                            value.isEmpty) {
                          return 'Please enter a password';
                        }

                        if (value.length < 8) {
                          return 'Password must be at least 8 characters';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _buildPasswordField(
                      controller:
                          confirmPasswordController,
                      label: 'Confirm Password',
                      hint: 'Re-enter your password',
                      obscureText:
                          obscureConfirmPassword,
                      onToggle: () {
                        setState(() {
                          obscureConfirmPassword =
                              !obscureConfirmPassword;
                        });
                      },
                      validator: (value) {
                        if (value == null ||
                            value.isEmpty) {
                          return 'Please confirm your password';
                        }

                        if (value !=
                            passwordController.text) {
                          return 'Passwords do not match';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    _buildTermsCheckbox(),

                    const SizedBox(height: 24),

                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed:
                            _isLoading ? null : _createAccount,
                        child: _isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Create Account',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight:
                                      FontWeight.bold,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    _buildLoginLink(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 82,
          height: 82,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                AppColors.primary,
                AppColors.teal,
                AppColors.green,
              ],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(
            Icons.person_add_alt_1,
            color: Colors.white,
            size: 40,
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          'Create Account',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Join the Sahyadri BConnect community',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(
          icon,
          color: AppColors.primary,
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool obscureText,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: const Icon(
          Icons.lock_outline,
          color: AppColors.primary,
        ),
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            obscureText
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: AppColors.textSecondary,
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildTermsCheckbox() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: acceptTerms,
          activeColor: AppColors.primary,
          onChanged: _isLoading
              ? null
              : (value) {
                  setState(() {
                    acceptTerms = value ?? false;
                  });
                },
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'I agree to the Terms & Conditions and Privacy Policy.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Already have an account? ',
          style: TextStyle(
            color: AppColors.textSecondary,
          ),
        ),
        TextButton(
          onPressed: _isLoading
              ? null
              : () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LoginScreen(),
                    ),
                  );
                },
          child: const Text(
            'Login',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
