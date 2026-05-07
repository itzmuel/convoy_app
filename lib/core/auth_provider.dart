import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  bool get isSignedIn => _auth.currentUser != null;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ─── Sign Up ─────────────────────────────────────────────────────────────
  Future<String?> signUp({
    required String email,
    required String password,
    required String name,
    required String carNickname,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _db.collection('users').doc(cred.user!.uid).set({
        'name': name.trim(),
        'carNickname': carNickname.trim(),
        'email': email.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      notifyListeners();
      return null; // success
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    }
  }

  // ─── Sign In ─────────────────────────────────────────────────────────────
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    }
  }

  // ─── Sign Out ────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  // ─── Fetch Profile ───────────────────────────────────────────────────────
  Future<Map<String, String>> fetchProfile() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return {'name': '', 'carNickname': ''};
    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data();
    return {
      'name': (data?['name'] as String?) ?? '',
      'carNickname': (data?['carNickname'] as String?) ?? '',
    };
  }

  // ─── Update Profile ──────────────────────────────────────────────────────
  Future<void> updateProfile({
    required String name,
    required String carNickname,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({
      'name': name.trim(),
      'carNickname': carNickname.trim(),
    });
  }

  String _authError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'An account with that email already exists.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
