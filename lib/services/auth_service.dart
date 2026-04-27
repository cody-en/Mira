import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AuthService extends ChangeNotifier {
  ValueNotifier<bool> isLoggedInn = ValueNotifier(false);
  String? _currentUserId;

  String? get currentUserIdd => _currentUserId;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  bool get isLoggedIn => _auth.currentUser != null;
  String? get currentUserId => _auth.currentUser?.uid;
  User? get currentUser => _auth.currentUser;

  AuthService() {
    // Firebase tự động duy trì session. Lắng nghe thay đổi trạng thái
    _auth.authStateChanges().listen((_) => notifyListeners());
  }

  Future<void> login() async {
    // Simulate a login process
    await Future.delayed(const Duration(seconds: 1));
    _currentUserId = 'user_123'; // Assign a dummy user ID
    isLoggedInn.value = true;
    notifyListeners();
  }

  Future<void> logout() async {
    // Simulate a logout process
    await Future.delayed(const Duration(seconds: 1));
    _currentUserId = null;
    isLoggedInn.value = false;
    notifyListeners();
  }

  // Add methods for Google, Apple, Email, Phone sign-in later
  // 🔹 Google
  Future<void> signInWithGoogle() async {
    if (!kIsWeb) {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return;
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await _auth.signInWithCredential(credential);
    }
  }

  // 🔹 Apple
  Future<void> signInWithApple() async {
    if (!kIsWeb) {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
      );
      final oauthCredential = OAuthProvider("apple.com").credential(
        idToken: appleCredential.identityToken.toString(),
        accessToken: appleCredential.authorizationCode.toString(),
      );
      await _auth.signInWithCredential(oauthCredential);
    }
  }

  // 🔹 Email/Password
  Future<void> signInWithEmailPassword(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> registerWithEmailPassword(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(email: email, password: password);
  }

  // 🔹 Phone OTP
  String? _verificationId;
  Future<void> sendPhoneOtp(String phoneNumber) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (e) => throw e,
      codeSent: (String verificationId, int? resendToken) => _verificationId = verificationId,
      codeAutoRetrievalTimeout: (String verificationId) => _verificationId = verificationId,
    );
  }

  Future<void> verifyPhoneOtp(String otp) async {
    if (_verificationId == null) throw Exception("Chưa gửi OTP");
    final credential = PhoneAuthProvider.credential(
      verificationId: _verificationId!,
      smsCode: otp,
    );
    await _auth.signInWithCredential(credential);
  }

  // 🔹 Logout (Xóa session Firebase & local)
  Future<void> logoutFirebase() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
    notifyListeners(); // Trigger AuthRouter quay về Login
  }
}
