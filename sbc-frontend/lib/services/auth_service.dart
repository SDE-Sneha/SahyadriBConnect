import 'package:amplify_auth_cognito/amplify_auth_cognito.dart';
import 'package:amplify_flutter/amplify_flutter.dart';

class AuthService {
  /// Sign in with email and password.
  ///
  /// Returns true when Cognito completes the sign-in.
  /// Returns false when Cognito requires another step.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final result = await Amplify.Auth.signIn(
        username: email.trim(),
        password: password,
      );

      safePrint(
        'Sign-in next step: ${result.nextStep.signInStep}',
      );

      return result.isSignedIn;
    } on AuthException catch (e) {
      safePrint(
        'Sign-in failed: ${e.message}',
      );
      rethrow;
    }
  }

  /// Register a new user in Cognito.
  Future<SignUpResult> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final result = await Amplify.Auth.signUp(
        username: email.trim(),
        password: password,
        options: SignUpOptions(
          userAttributes: {
            AuthUserAttributeKey.email: email.trim(),
            AuthUserAttributeKey.name: name.trim(),
          },
        ),
      );

      safePrint(
        'Sign-up next step: ${result.nextStep.signUpStep}',
      );

      return result;
    } on AuthException catch (e) {
      safePrint(
        'Sign-up failed: ${e.message}',
      );
      rethrow;
    }
  }

  /// Confirm the verification code sent by Cognito.
  Future<SignUpResult> confirmSignUp({
    required String email,
    required String confirmationCode,
  }) async {
    try {
      final result = await Amplify.Auth.confirmSignUp(
        username: email.trim(),
        confirmationCode: confirmationCode.trim(),
      );

      safePrint(
        'Confirmation next step: ${result.nextStep.signUpStep}',
      );

      return result;
    } on AuthException catch (e) {
      safePrint(
        'Confirmation failed: ${e.message}',
      );
      rethrow;
    }
  }

  /// Sign out the current user from Cognito.
  Future<void> signOut() async {
    try {
      await Amplify.Auth.signOut();

      safePrint(
        'User signed out successfully',
      );
    } on AuthException catch (e) {
      safePrint(
        'Sign-out failed: ${e.message}',
      );
      rethrow;
    }
  }

  /// Check whether a valid Cognito session exists.
  Future<bool> isSignedIn() async {
    try {
      final session = await Amplify.Auth.fetchAuthSession();

      safePrint(
        'User signed in: ${session.isSignedIn}',
      );

      return session.isSignedIn;
    } on AuthException catch (e) {
      safePrint(
        'Unable to check auth session: ${e.message}',
      );
      return false;
    }
  }

  /// Get the currently authenticated Cognito user.
  Future<AuthUser> getCurrentUser() async {
    try {
      final user = await Amplify.Auth.getCurrentUser();

      safePrint(
        'Current user: ${user.username}',
      );

      return user;
    } on AuthException catch (e) {
      safePrint(
        'Unable to get current user: ${e.message}',
      );
      rethrow;
    }
  }

  /// Get the Cognito access token for the
  /// currently authenticated user.
  ///
  /// This token will be sent to the Spring Boot
  /// backend as:
  ///
  /// Authorization: Bearer 
  Future<String> getAccessToken() async {
    try {
      final session = await Amplify.Auth.fetchAuthSession();

      if (!session.isSignedIn) {
        throw Exception(
          'User is not signed in.',
        );
      }

      final cognitoSession =
          session as CognitoAuthSession;

      final tokensResult =
          cognitoSession.userPoolTokensResult;

      final tokens = tokensResult.value;

      final accessToken = tokens.accessToken.raw;

      safePrint(
        'Cognito access token retrieved successfully.',
      );

      return accessToken;
    } on AuthException catch (e) {
      safePrint(
        'Unable to get access token: ${e.message}',
      );
      rethrow;
    }
  } 

  // ================================================================
  // FORGOT PASSWORD
  // ================================================================

  /// Start the forgot-password flow.
  ///
  /// Cognito sends a verification code to the user's
  /// configured recovery destination, usually email.
  Future<ResetPasswordResult> resetPassword({
    required String email,
  }) async {
    try {
      final result = await Amplify.Auth.resetPassword(
        username: email.trim(),
      );

      safePrint(
        'Reset password next step: '
        '${result.nextStep.updateStep}',
      );

      return result;
    } on AuthException catch (e) {
      safePrint(
        'Reset password failed: ${e.message}',
      );
      rethrow;
    }
  }

  /// Complete the forgot-password flow with the code
  /// received from Cognito and the new password.
  Future<ResetPasswordResult> confirmResetPassword({
    required String email,
    required String confirmationCode,
    required String newPassword,
  }) async {
    try {
      final result = await Amplify.Auth.confirmResetPassword(
        username: email.trim(),
        newPassword: newPassword,
        confirmationCode: confirmationCode.trim(),
      );

      safePrint(
        'Password reset next step: '
        '${result.nextStep.updateStep}',
      );

      return result;
    } on AuthException catch (e) {
      safePrint(
        'Confirm password reset failed: ${e.message}',
      );
      rethrow;
    }
  }

  Future<Map<String, String>> getUserAttributes() async {
    try {
      final attributes =
          await Amplify.Auth.fetchUserAttributes();

      final result = <String, String>{};

      for (final attribute in attributes) {
        result[attribute.userAttributeKey.key] =
            attribute.value;
      }

      safePrint(
        'Cognito user attributes retrieved successfully.',
      );

      return result;
    } on AuthException catch (e) {
      safePrint(
        'Unable to get user attributes: ${e.message}',
      );
      rethrow;
    }
  }

  Future<String?> getIdToken() async {
    try {
      final session = await Amplify.Auth.fetchAuthSession();

      if (!session.isSignedIn) {
        return null;
      }

      final cognitoSession =
          session as CognitoAuthSession;

      return cognitoSession.userPoolTokensResult.value.idToken.raw;
    } on Exception catch (e) {
      safePrint('Failed to get ID token: $e');
      return null;
    }
  }

}