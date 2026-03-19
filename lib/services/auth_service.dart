import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService extends ChangeNotifier {
  FirebaseAuth? _auth;
  GoogleSignIn? _googleSignIn;
  final bool _firebaseReady;

  AuthService({bool firebaseReady = false}) : _firebaseReady = firebaseReady {
    if (_firebaseReady) {
      _auth = FirebaseAuth.instance;
      _googleSignIn = GoogleSignIn();
    }
  }

  User? get currentUser => _auth?.currentUser;
  bool get isLoggedIn => _auth?.currentUser != null;

  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? const Stream.empty();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  // ─── Email/Password Sign Up ───────────────────────────────────
  Future<User?> signUpWithEmail(
    String email,
    String password,
    String name,
  ) async {
    if (!_firebaseReady) {
      _error = 'Firebase is not configured';
      notifyListeners();
      return null;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final UserCredential userCredential = await _auth!
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );

      // Update display name
      if (name.trim().isNotEmpty) {
        await userCredential.user?.updateDisplayName(name.trim());
        await userCredential.user?.reload();
      }

      _isLoading = false;
      notifyListeners();
      return _auth!.currentUser;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Sign up failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // ─── Send Email Verification ──────────────────────────────────
  Future<bool> sendEmailVerification() async {
    if (!_firebaseReady || _auth?.currentUser == null) {
      _error = 'User not logged in';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _auth!.currentUser!.sendEmailVerification();

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to send verification email: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ─── Check if Email is Verified ───────────────────────────────
  Future<bool> isEmailVerified() async {
    if (!_firebaseReady || _auth?.currentUser == null) {
      return false;
    }

    try {
      await _auth!.currentUser!.reload();
      return _auth!.currentUser!.emailVerified;
    } catch (e) {
      return false;
    }
  }

  // ─── Delete Unverified Account ────────────────────────────────
  Future<bool> deleteUnverifiedAccount() async {
    if (!_firebaseReady || _auth?.currentUser == null) {
      return false;
    }

    try {
      await _auth!.currentUser!.delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  // ─── Email/Password Sign In ───────────────────────────────────
  Future<User?> signInWithEmail(String email, String password) async {
    if (!_firebaseReady) {
      _error = 'Firebase is not configured';
      notifyListeners();
      return null;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final UserCredential userCredential = await _auth!
          .signInWithEmailAndPassword(email: email.trim(), password: password);

      _isLoading = false;
      notifyListeners();
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Sign in failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // ─── Google Sign-In ───────────────────────────────────────────
  Future<User?> signInWithGoogle() async {
    if (!_firebaseReady) {
      _error = 'Firebase is not configured';
      notifyListeners();
      return null;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      if (kIsWeb) {
        // Web: use popup
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');

        final UserCredential userCredential = await _auth!.signInWithPopup(
          googleProvider,
        );

        _isLoading = false;
        notifyListeners();
        return userCredential.user;
      } else {
        // Mobile: use GoogleSignIn package
        final GoogleSignInAccount? googleUser = await _googleSignIn!.signIn();
        if (googleUser == null) {
          _isLoading = false;
          notifyListeners();
          return null; // User cancelled
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        final UserCredential userCredential = await _auth!.signInWithCredential(
          credential,
        );

        _isLoading = false;
        notifyListeners();
        return userCredential.user;
      }
    } catch (e) {
      _error = 'Google sign in failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // ─── Password Reset ──────────────────────────────────────────
  Future<bool> resetPassword(String email) async {
    if (!_firebaseReady) {
      _error = 'Firebase is not configured';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _auth!.sendPasswordResetEmail(email: email.trim());

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Reset failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ─── Sign Out ─────────────────────────────────────────────────
  Future<void> signOut() async {
    if (!_firebaseReady) return;

    try {
      await _googleSignIn?.signOut();
      await _auth?.signOut();
      notifyListeners();
    } catch (e) {
      _error = 'Sign out failed: ${e.toString()}';
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ─── Friendly Error Messages ──────────────────────────────────
  String _getErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'อีเมลนี้ถูกใช้แล้ว';
      case 'invalid-email':
        return 'รูปแบบอีเมลไม่ถูกต้อง';
      case 'weak-password':
        return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
      case 'user-not-found':
        return 'ไม่พบบัญชีนี้';
      case 'wrong-password':
        return 'รหัสผ่านผิด';
      case 'user-disabled':
        return 'บัญชีนี้ถูกระงับ';
      case 'too-many-requests':
        return 'ลองใหม่ภายหลัง มีการเข้าสู่ระบบผิดพลาดหลายครั้ง';
      case 'invalid-credential':
        return 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';
      default:
        return 'เกิดข้อผิดพลาด: $code';
    }
  }
}
