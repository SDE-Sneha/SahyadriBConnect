import 'package:flutter/material.dart';
import 'package:amplify_flutter/amplify_flutter.dart';

import '../../theme/app_theme.dart';
import '../../services/auth_service.dart';
import 'login_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final emailController = TextEditingController();
  final codeController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController =
      TextEditingController();

  final AuthService _authService = AuthService();

  bool _isLoading = false;
  bool _codeSent = false;

  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  @override
  void dispose() {
    emailController.dispose();
    codeController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();

    super.dispose();
  }

  // ================================================================
  // SEND RESET CODE
  // ================================================================

  Future<void> _sendResetCode() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _authService.resetPassword(
        email: emailController.text.trim(),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      safePrint(
        'Reset password step: '
        '${result.nextStep.updateStep}',
      );

      setState(() {
        _codeSent = true;
      });

      _showMessage(
        'A verification code has been sent to your email.',
      );
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      _showMessage(e.message);
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      safePrint(
        'Unexpected reset password error: $e',
      );

      _showMessage(
        'Something went wrong. Please try again.',
      );
    }
  }

  // ================================================================
  // RESET PASSWORD
  // ================================================================

  Future<void> _resetPassword() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      await _authService.confirmResetPassword(
        email: emailController.text.trim(),
        confirmationCode: codeController.text.trim(),
        newPassword: passwordController.text,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      await _showSuccessDialog();
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      _showMessage(e.message);
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      safePrint(
        'Unexpected confirm reset error: $e',
      );

      _showMessage(
        'Something went wrong. Please try again.',
      );
    }
  }

  // ================================================================
  // SUCCESS
  // ================================================================

  Future<void> _showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(
            Icons.check_circle,
            color: AppColors.green,
            size: 56,
          ),
          title: const Text(
            'Password Reset',
            textAlign: TextAlign.center,
          ),
          content: const Text(
            'Your password has been reset successfully. '
            'You can now log in with your new password.',
            textAlign: TextAlign.center,
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LoginScreen(),
                    ),
                    (route) => false,
                  );
                },
                child: const Text('GO TO LOGIN'),
              ),
            ),
          ],
        );
      },
    );
  }

  // ================================================================
  // MESSAGE
  // ================================================================

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ================================================================
  // BUILD
  // ================================================================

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
                maxWidth: 480,
              ),
              child: Column(
                children: [
                  // ==================================================
                  // HEADER
                  // ==================================================

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 32,
                      horizontal: 24,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primaryDark,
                          AppColors.primary,
                          AppColors.teal,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius:
                          BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            color: Colors.white
                                .withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_reset,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          _codeSent
                              ? 'Enter the code sent to your email'
                              : 'Reset your BConnect password',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ==================================================
                  // FORM
                  // ==================================================

                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Email Address',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 8),

                        TextFormField(
                          controller: emailController,
                          keyboardType:
                              TextInputType.emailAddress,
                          enabled: !_codeSent,
                          decoration: const InputDecoration(
                            hintText: 'Enter your email',
                            prefixIcon: Icon(
                              Icons.email_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          validator: (value) {
                            if (value == null ||
                                value.trim().isEmpty) {
                              return 'Please enter your email';
                            }

                            if (!value.contains('@')) {
                              return 'Please enter a valid email';
                            }

                            return null;
                          },
                        ),

                        // ==================================================
                        // CODE + NEW PASSWORD
                        // ==================================================

                        if (_codeSent) ...[
                          const SizedBox(height: 20),

                          const Text(
                            'Verification Code',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  FontWeight.w600,
                              color:
                                  AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 8),

                          TextFormField(
                            controller: codeController,
                            keyboardType:
                                TextInputType.number,
                            maxLength: 6,
                            decoration:
                                const InputDecoration(
                              hintText:
                                  'Enter 6-digit code',
                              prefixIcon: Icon(
                                Icons.verified_outlined,
                                color:
                                    AppColors.primary,
                              ),
                              counterText: '',
                            ),
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Please enter the verification code';
                              }

                              if (value.trim().length !=
                                  6) {
                                return 'Code must be 6 digits';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 20),

                          const Text(
                            'New Password',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  FontWeight.w600,
                              color:
                                  AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 8),

                          TextFormField(
                            controller:
                                passwordController,
                            obscureText:
                                obscurePassword,
                            decoration:
                                InputDecoration(
                              hintText:
                                  'Enter new password',
                              prefixIcon:
                                  const Icon(
                                Icons.lock_outline,
                                color:
                                    AppColors.primary,
                              ),
                              suffixIcon:
                                  IconButton(
                                icon: Icon(
                                  obscurePassword
                                      ? Icons
                                          .visibility_outlined
                                      : Icons
                                          .visibility_off_outlined,
                                ),
                                onPressed: () {
                                  setState(() {
                                    obscurePassword =
                                        !obscurePassword;
                                  });
                                },
                              ),
                            ),
                            validator: (value) {
                              if (value == null ||
                                  value.isEmpty) {
                                return 'Please enter a new password';
                              }

                              if (value.length < 8) {
                                return 'Password must be at least 8 characters';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 20),

                          const Text(
                            'Confirm New Password',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  FontWeight.w600,
                              color:
                                  AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 8),

                          TextFormField(
                            controller:
                                confirmPasswordController,
                            obscureText:
                                obscureConfirmPassword,
                            decoration:
                                InputDecoration(
                              hintText:
                                  'Confirm new password',
                              prefixIcon:
                                  const Icon(
                                Icons.lock_outline,
                                color:
                                    AppColors.primary,
                              ),
                              suffixIcon:
                                  IconButton(
                                icon: Icon(
                                  obscureConfirmPassword
                                      ? Icons
                                          .visibility_outlined
                                      : Icons
                                          .visibility_off_outlined,
                                ),
                                onPressed: () {
                                  setState(() {
                                    obscureConfirmPassword =
                                        !obscureConfirmPassword;
                                  });
                                },
                              ),
                            ),
                            validator: (value) {
                              if (value == null ||
                                  value.isEmpty) {
                                return 'Please confirm your password';
                              }

                              if (value !=
                                  passwordController
                                      .text) {
                                return 'Passwords do not match';
                              }

                              return null;
                            },
                          ),
                        ],

                        const SizedBox(height: 28),

                        // ==================================================
                        // BUTTON
                        // ==================================================

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading
                                ? null
                                : (_codeSent
                                    ? _resetPassword
                                    : _sendResetCode),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child:
                                        CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    _codeSent
                                        ? 'RESET PASSWORD'
                                        : 'SEND CODE',
                                    style:
                                        const TextStyle(
                                      fontSize: 16,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // ==================================================
                        // BACK TO LOGIN
                        // ==================================================

                        Center(
                          child: TextButton.icon(
                            onPressed: _isLoading
                                ? null
                                : () {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const LoginScreen(),
                                      ),
                                    );
                                  },
                            icon: const Icon(
                              Icons.arrow_back,
                            ),
                            label: const Text(
                              'Back to Login',
                            ),
                          ),
                        ),

                        // ==================================================
                        // RESEND CODE
                        // ==================================================

                        if (_codeSent)
                          Center(
                            child: TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : _sendResetCode,
                              child: const Text(
                                'Resend Code',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}