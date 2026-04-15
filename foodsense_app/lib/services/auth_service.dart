import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _auth         = FirebaseAuth.instance;
  final _googleSignIn = GoogleSignIn();

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw AuthException('Sign-in was cancelled.');
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken:     googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      return userCredential.user!;

    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendlyFirebaseError(e.code));

    } on PlatformException catch (e) {
      // Common cause: SHA-1 not registered, wrong package name, or
      // google-services.json not updated after adding the fingerprint
      throw AuthException(
        'Google Sign-In error: ${e.message ?? e.code}\n\n'
            'Check: SHA-1 fingerprint added in Firebase console, '
            'google-services.json re-downloaded and replaced.',
      );

    } catch (e) {
      if (e is AuthException) rethrow;
      // Show the REAL error message so we know what went wrong
      throw AuthException('Sign-in failed: ${e.toString()}');
    }
  }

  Future<void> signOut() async {
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
  }

  String _friendlyFirebaseError(String code) => switch (code) {
    'account-exists-with-different-credential' =>
    'An account already exists with this email.',
    'network-request-failed' =>
    'No internet connection. Check your network.',
    'sign_in_failed' =>
    'SHA-1 fingerprint missing in Firebase console.',
    _ => 'Firebase error [$code]. Please try again.',
  };
}

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => 'AuthException: $message';
}