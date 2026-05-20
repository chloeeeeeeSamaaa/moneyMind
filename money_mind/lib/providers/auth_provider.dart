import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/local_database_service.dart';
import '../services/storage_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final StorageService _storageService = StorageService();
  final LocalDatabaseService _localDb = LocalDatabaseService();

  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  String _errorMessage = '';

  // ── Getters ───────────────────────────────────────────────────────────────

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _status == AuthStatus.loading;
  bool get isEmailUser => _authService.isEmailUser;

  // ── Constructor: listen to auth state ─────────────────────────────────────

  AuthProvider() {
    _init();
  }

  void _init() {
    _authService.authStateChanges.listen((User? firebaseUser) async {
      if (firebaseUser == null) {
        _status = AuthStatus.unauthenticated;
        _user = null;
        notifyListeners();
        return;
      }

      // Already populated by login/register — skip redundant fetch
      if (_user != null && _user!.uid == firebaseUser.uid) return;

      // Cold start: fetch from Firestore (cached offline by Firestore persistence)
      final user = await _authService.fetchUser(firebaseUser.uid);
      if (user != null) {
        _user = user;
        _status = AuthStatus.authenticated;
      } else {
        // Offline with no Firestore cache — build minimal user from FirebaseAuth
        _user = UserModel(
          uid: firebaseUser.uid,
          fullName: firebaseUser.displayName ?? 'User',
          email: firebaseUser.email ?? '',
          profileImage: firebaseUser.photoURL ?? '',
          createdAt: DateTime.now(),
          totalSavings: 0.0,
          reminderEnabled: false,
        );
        _status = AuthStatus.authenticated;
      }
      notifyListeners();
    });
  }

  // ── Register ──────────────────────────────────────────────────────────────

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required File? profileImage,
  }) async {
    try {
      _setLoading();

      final user = await _authService.register(
        fullName: fullName,
        email: email,
        password: password,
        profileImageUrl: '',
      );

      // Save profile image locally first (works offline)
      if (profileImage != null) {
        final localPath = await _storageService.uploadProfileImage(
          uid: user.uid,
          imageFile: profileImage,
        );
        await _authService.updateUser(user.uid, {'profileImage': localPath});
        _user = user.copyWith(profileImage: localPath);
      } else {
        _user = user;
      }

      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      return false;
    }
  }

  // ── Login ─────────────────────────────────────────────────────────────────

  Future<bool> login({required String email, required String password}) async {
    try {
      _setLoading();
      _user = await _authService.login(email: email, password: password);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      return false;
    }
  }

  // ── Google Sign-In ────────────────────────────────────────────────────────

  Future<bool> signInWithGoogle() async {
    try {
      _setLoading();
      _user = await _authService.signInWithGoogle();
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      return false;
    }
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    final uid = _user?.uid;
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
    await _authService.logout();
    // Clear local Hive data for this user
    if (uid != null) {
      await _localDb.clearUserData(uid);
    }
  }

  // ── Update Profile ────────────────────────────────────────────────────────

  Future<bool> updateProfile({String? fullName, File? profileImage}) async {
    if (_user == null) return false;
    try {
      _setLoading();
      final updates = <String, dynamic>{};

      if (fullName != null && fullName.trim().isNotEmpty) {
        updates['fullName'] = fullName.trim();
      }

      if (profileImage != null) {
        // Evict old cached image so Image.file reloads the new file
        if (_user!.profileImage.isNotEmpty &&
            StorageService.isLocalPath(_user!.profileImage)) {
          await FileImage(File(_user!.profileImage)).evict();
        }
        final localPath = await _storageService.uploadProfileImage(
          uid: _user!.uid,
          imageFile: profileImage,
        );
        updates['profileImage'] = localPath;
      }

      if (updates.isNotEmpty) {
        await _authService.updateUser(_user!.uid, updates);
        _user = _user!.copyWith(
          fullName: updates['fullName'] as String? ?? _user!.fullName,
          profileImage: updates['profileImage'] as String? ?? _user!.profileImage,
        );
      }

      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      return false;
    }
  }

  // ── Change Password ───────────────────────────────────────────────────────

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _authService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return null;
    } catch (e) {
      return e.toString().replaceAll('Exception: ', '');
    }
  }

  // ── Update Total Savings ──────────────────────────────────────────────────

  Future<void> updateTotalSavings(double amount) async {
    if (_user == null) return;
    try {
      await _authService.updateUser(_user!.uid, {'totalSavings': amount});
      _user = _user!.copyWith(totalSavings: amount);
      notifyListeners();
    } catch (e) {
      debugPrint('Update savings error: $e');
    }
  }

  // ── Toggle Reminder ───────────────────────────────────────────────────────

  Future<void> toggleReminder(bool enabled) async {
    if (_user == null) return;
    try {
      await _authService.updateUser(_user!.uid, {'reminderEnabled': enabled});
      _user = _user!.copyWith(reminderEnabled: enabled);
      notifyListeners();
    } catch (e) {
      debugPrint('Toggle reminder error: $e');
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _setLoading() {
    _status = AuthStatus.loading;
    _errorMessage = '';
    notifyListeners();
  }

  void _setError(String message) {
    _status = AuthStatus.error;
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = '';
    _status = _user != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    notifyListeners();
  }
}
