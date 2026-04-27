import 'package:flutter/material.dart';

class AuthService extends ChangeNotifier {
  ValueNotifier<bool> isLoggedIn = ValueNotifier(false);
  String? _currentUserId;

  String? get currentUserId => _currentUserId;

  Future<void> login() async {
    // Simulate a login process
    await Future.delayed(const Duration(seconds: 1));
    _currentUserId = 'user_123'; // Assign a dummy user ID
    isLoggedIn.value = true;
    notifyListeners();
  }

  Future<void> logout() async {
    // Simulate a logout process
    await Future.delayed(const Duration(seconds: 1));
    _currentUserId = null;
    isLoggedIn.value = false;
    notifyListeners();
  }

  // Add methods for Google, Apple, Email, Phone sign-in later
}
