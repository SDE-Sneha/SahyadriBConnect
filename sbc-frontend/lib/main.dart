import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:amplify_auth_cognito/amplify_auth_cognito.dart';
import 'package:amplify_flutter/amplify_flutter.dart';

import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await _configureAmplify();

  runApp(const SahyadriBConnectApp());
}

Future<void> _configureAmplify() async {
  try {
    final configString = await rootBundle.loadString(
      'amplify_outputs.json',
    );

    await Amplify.addPlugin(
      AmplifyAuthCognito(),
    );

    await Amplify.configure(configString);

    safePrint(
      'Sahyadri BConnect: Amplify configured successfully',
    );
  } on AmplifyAlreadyConfiguredException {
    safePrint(
      'Amplify is already configured.',
    );
  } on Exception catch (e) {
    safePrint(
      'Error configuring Amplify: $e',
    );
  }
}

class SahyadriBConnectApp extends StatelessWidget {
  const SahyadriBConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sahyadri BConnect',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B87),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5FAFA),
      ),
      home: const SplashScreen(),
    );
  }
}