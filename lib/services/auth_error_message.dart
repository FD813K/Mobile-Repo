import 'package:firebase_auth/firebase_auth.dart';

String authErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'email-already-in-use':
      return 'An account already exists for this email.';
    case 'invalid-email':
      return 'Please enter a valid email address.';
    case 'weak-password':
      return 'Choose a stronger password with at least 6 characters.';
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
      return 'The email or password is incorrect.';
    case 'network-request-failed':
      return 'Unable to reach Firebase. Check your internet connection.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait and try again.';
    case 'configuration-not-found':
      return 'Firebase Authentication is not configured for this project. '
          'Set up Authentication and enable Email/Password in the Firebase '
          'Console.';
    case 'operation-not-allowed':
      return 'Email/password sign-in is disabled. Enable the Email/Password '
          'provider in Firebase Console → Authentication → Sign-in method.';
    default:
      return 'Authentication failed (${error.code}). Please try again.';
  }
}
