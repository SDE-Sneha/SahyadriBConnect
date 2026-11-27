import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../widgets/app_logo.dart';
import '../auth/login_screen.dart';
import '../home/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();

    _checkAuthentication();
  }

  Future<void> _checkAuthentication() async {
    // Keep the splash screen visible for 2 seconds.
    await Future.delayed(
      const Duration(seconds: 2),
    );

    if (!mounted) {
      return;
    }

    try {
      final isSignedIn =
          await _authService.isSignedIn();

      safePrint(
        'SPLASH - USER SIGNED IN: $isSignedIn',
      );

      if (!mounted) {
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => isSignedIn
              ? const HomeScreen()
              : const LoginScreen(),
        ),
      );
    } on AuthException catch (e) {
      safePrint(
        'SPLASH - AUTH ERROR: ${e.message}',
      );

      if (!mounted) {
        return;
      }

      // If authentication cannot be determined,
      // safely send the user to Login.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
      );
    } catch (e) {
      safePrint(
        'SPLASH - UNEXPECTED ERROR: $e',
      );

      if (!mounted) {
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                const AppLogo(
                  size: 110,
                ),

                const SizedBox(height: 24),

                Text(
                  'Sahyadri BConnect',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 8),

                Text(
                  'Connecting local businesses',
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 32),

                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}