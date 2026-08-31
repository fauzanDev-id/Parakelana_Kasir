import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/database_service.dart';

class AuthProvider extends ChangeNotifier {
  FirebaseAuth? _authInstance;
  FirebaseAuth? get _auth {
    if (!DatabaseService.instance.isFirebaseEnabled) return null;
    _authInstance ??= FirebaseAuth.instance;
    return _authInstance;
  }
  UserModel? _currentUser;
  bool _isLocked = true;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  bool get isLocked => _isLocked;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  // Check for existing auth session on app start
  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    await DatabaseService.instance.initialize();

    // Check Firebase authentication status
    if (DatabaseService.instance.isFirebaseEnabled && _auth != null) {
      final firebaseUser = _auth!.currentUser;
      if (firebaseUser != null) {
        _currentUser = await DatabaseService.instance.getUserProfile(firebaseUser.uid);
      }
    } else {
      // Offline fallback: load mock user if exists
      _currentUser = await DatabaseService.instance.getUserProfile('mock_user_id');
    }

    if (_currentUser != null) {
      DatabaseService.instance.setUserId(_currentUser!.id);
    }

    _isLoading = false;
    notifyListeners();
  }

  // Lock / Unlock app
  void lock() {
    _isLocked = true;
    notifyListeners();
  }

  bool verifyPin(String enteredPin) {
    if (_currentUser == null) return false;
    if (_currentUser!.pin == enteredPin) {
      _isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> updatePin(String newPin) async {
    if (_currentUser == null) return false;
    _currentUser = _currentUser!.copyWith(pin: newPin);
    await DatabaseService.instance.saveUserProfile(_currentUser!);
    _isLocked = false; // Unlock after setting PIN
    notifyListeners();
    return true;
  }

  // Login
  Future<String?> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      if (DatabaseService.instance.isFirebaseEnabled) {
        final credential = await _auth!.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        if (credential.user != null) {
          _currentUser = await DatabaseService.instance.getUserProfile(credential.user!.uid);
          if (_currentUser == null) {
            // First login but no profile doc yet
            _currentUser = UserModel(
              id: credential.user!.uid,
              email: email,
              shopName: 'Toko Saya',
              shopAddress: '',
              phone: '',
              pin: '',
              createdAt: DateTime.now(),
            );
            await DatabaseService.instance.saveUserProfile(_currentUser!);
          }
        }
      } else {
        // Offline Mock Login
        if (email.isNotEmpty && password.isNotEmpty) {
          _currentUser = UserModel(
            id: 'mock_user_id',
            email: email,
            shopName: 'Toko Saya',
            shopAddress: '',
            phone: '',
            pin: '',
            createdAt: DateTime.now(),
          );
          await DatabaseService.instance.saveUserProfile(_currentUser!);
        } else {
          throw Exception("Email dan password tidak boleh kosong");
        }
      }
      
      if (_currentUser != null) {
        DatabaseService.instance.setUserId(_currentUser!.id);
      }
      
      _isLocked = true;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      String errorMsg = e.toString();
      // Make Firebase error messages user-friendly
      if (errorMsg.contains('user-not-found')) {
        return 'Akun tidak ditemukan. Silakan daftar terlebih dahulu.';
      } else if (errorMsg.contains('wrong-password') || errorMsg.contains('invalid-credential')) {
        return 'Email atau password salah.';
      } else if (errorMsg.contains('invalid-email')) {
        return 'Format email tidak valid.';
      } else if (errorMsg.contains('too-many-requests')) {
        return 'Terlalu banyak percobaan. Silakan coba lagi nanti.';
      }
      return errorMsg.replaceAll(RegExp(r'\[.*?\]'), '').trim();
    }
  }

  // Register
  Future<String?> register(String email, String password, String shopName, String phone, String address) async {
    _isLoading = true;
    notifyListeners();

    try {
      if (DatabaseService.instance.isFirebaseEnabled) {
        final credential = await _auth!.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        if (credential.user != null) {
          _currentUser = UserModel(
            id: credential.user!.uid,
            email: email,
            shopName: shopName,
            shopAddress: address,
            phone: phone,
            pin: '',
            createdAt: DateTime.now(),
          );
          await DatabaseService.instance.saveUserProfile(_currentUser!);
        }
      } else {
        // Offline Register
        _currentUser = UserModel(
          id: 'mock_user_id',
          email: email,
          shopName: shopName,
          shopAddress: address,
          phone: phone,
          pin: '',
          createdAt: DateTime.now(),
        );
        await DatabaseService.instance.saveUserProfile(_currentUser!);
      }
      
      if (_currentUser != null) {
        DatabaseService.instance.setUserId(_currentUser!.id);
      }
      
      _isLocked = true;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      String errorMsg = e.toString();
      if (errorMsg.contains('email-already-in-use')) {
        return 'Email sudah terdaftar. Silakan login.';
      } else if (errorMsg.contains('weak-password')) {
        return 'Password terlalu lemah. Minimal 6 karakter.';
      } else if (errorMsg.contains('invalid-email')) {
        return 'Format email tidak valid.';
      }
      return errorMsg.replaceAll(RegExp(r'\[.*?\]'), '').trim();
    }
  }

  // Update Profile
  Future<void> updateProfile({
    required String shopName,
    required String phone,
    required String address,
    String? logoBase64,
    String? receiptHeader,
    String? receiptFooter,
    String? waTemplate,
  }) async {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(
      shopName: shopName,
      phone: phone,
      shopAddress: address,
      logoBase64: logoBase64,
      receiptHeader: receiptHeader,
      receiptFooter: receiptFooter,
      waTemplate: waTemplate,
    );
    await DatabaseService.instance.saveUserProfile(_currentUser!);
    notifyListeners();
  }

  // Logout
  Future<void> logout() async {
    if (DatabaseService.instance.isFirebaseEnabled && _auth != null) {
      await _auth!.signOut();
    }
    DatabaseService.instance.currentUserId = null;
    _currentUser = null;
    _isLocked = true;
    notifyListeners();
  }
}
