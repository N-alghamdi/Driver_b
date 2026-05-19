import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  // check if someone is currently logged in
  bool get isLoggedIn => _auth.currentUser != null;

  // get display name, fallback to email prefix if name not set
  String? get userName {
    if (_auth.currentUser == null) return null;
    if (_auth.currentUser!.displayName != null) {
      return _auth.currentUser!.displayName;
    }
    if (_auth.currentUser!.email != null) {
      // using the part before @ as the username
      return _auth.currentUser!.email!.split('@').first;
    }
    return null;
  }

  String? get userEmail => _auth.currentUser?.email;
  String? get userId => _auth.currentUser?.uid;
  // stream of auth changes, used by AppGate to decide which screen to show
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Login
  Future<bool> userLogin(String email, String password) async {
    _setLoading(true);
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      _clearError();
      return true;
    } on FirebaseAuthException catch (e) {
      // catching the firebase error so app dont crash 
      // and we can show error text on screen
      _setError(_mapError(e.code));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign Up
  Future<bool> userSignUp(String name, String email, String password) async {
    _setLoading(true);
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // save display name too, firebase only stores email by default
      await cred.user?.updateDisplayName(name);
      await cred.user?.reload();
      _clearError();
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_mapError(e.code));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Forgot Password
  Future<bool> sendPasswordResetEmail(String email) async {
    _setLoading(true);
    try {
      await _auth.sendPasswordResetEmail(email: email);
      _clearError();
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_mapError(e.code));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
    notifyListeners();
  }

  // Helpers
  void clearError() => _clearError();

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void _setError(String msg) {
    _error = msg;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }

  // converts firebase error codes into messages the user can actually understand
  String _mapError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
