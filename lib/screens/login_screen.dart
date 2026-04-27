import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();

/*  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Welcome to Mira Assistant'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await authService.login();
              },
              child: const Text('Login with Dummy Account'),
            ),
            // TODO: Add buttons for Google, Apple, Email, Phone login
          ],
        ),
      ),
    );
  }*/
}


class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _isLoginMode = true;
  bool _showOtp = false;
  bool _isLoading = false;


  void _handleGoogle() async {
    setState(() => _isLoading = true);
    try { await context.read<AuthService>().signInWithGoogle(); }
    finally { setState(() => _isLoading = false); }
  }

  void _handleApple() async {
    setState(() => _isLoading = true);
    try { await context.read<AuthService>().signInWithApple(); }
    finally { setState(() => _isLoading = false); }
  }

  void _handleEmail() async {
    setState(() => _isLoading = true);
    try {
      final s = context.read<AuthService>();
      if (_isLoginMode) await s.signInWithEmailPassword(_emailCtrl.text, _passCtrl.text);
      else await s.registerWithEmailPassword(_emailCtrl.text, _passCtrl.text);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    } finally { setState(() => _isLoading = false); }
  }

  void _handlePhoneStep1() async {
    setState(() => _isLoading = true);
    try {
      await context.read<AuthService>().sendPhoneOtp('+84${_phoneCtrl.text}');
      setState(() => _showOtp = true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi gửi OTP: $e')));
    } finally { setState(() => _isLoading = false); }
  }

  void _handlePhoneStep2() async {
    setState(() => _isLoading = true);
    try { await context.read<AuthService>().verifyPhoneOtp(_otpCtrl.text); }
    catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi OTP: $e')));
    } finally { setState(() => _isLoading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.deepPurple.shade200, Colors.blue.shade100])),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('🌸 Mira Assistant', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    await authService.login();
                  },
                  child: const Text('Login with Dummy Account'),
                ),
                const SizedBox(height: 30),
                _providerBtn(Icons.g_mobiledata, 'Google', _handleGoogle),
                if (Platform.isIOS || Platform.isMacOS)
                  const SizedBox(height: 12),
                if (Platform.isIOS || Platform.isMacOS)
                  _providerBtn(Icons.apple, 'Apple Account', _handleApple),
                const SizedBox(height: 12),
                _providerBtn(Icons.phone_android, 'Phone', _handlePhoneStep1),
                const Divider(height: 40),
                TextField(controller: _showOtp ? _otpCtrl: _phoneCtrl, keyboardType: _showOtp ? TextInputType.number : TextInputType.phone, decoration: InputDecoration(hintText: _showOtp ? 'Nhập OTP' : 'SĐT (VD: 912345678)', border: const OutlineInputBorder())),
                if (_showOtp) const SizedBox(height: 10),
                if (_showOtp) ElevatedButton(onPressed: _handlePhoneStep2, child: const Text('Xác thực OTP')),
                const SizedBox(height: 15),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(_isLoginMode ? 'Chưa có tài khoản? ' : 'Đã có tài khoản? '),
                  TextButton(onPressed: () => setState(() { _isLoginMode = !_isLoginMode; _showOtp = false; }), child: Text(_isLoginMode ? 'Đăng ký' : 'Đăng nhập')),
                ]),
                if (!_showOtp) TextField(controller: _emailCtrl, decoration: const InputDecoration(hintText: 'Email', border: OutlineInputBorder())),
                if (!_showOtp) const SizedBox(height: 10),
                if (!_showOtp) TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(hintText: 'Mật khẩu', border: OutlineInputBorder())),
                if (!_showOtp) const SizedBox(height: 10),
                if (!_showOtp) ElevatedButton(onPressed: _handleEmail, child: Text(_isLoginMode ? 'Đăng ký' : 'Đăng nhập')),
                if (_isLoading) const Padding(padding: EdgeInsets.only(top: 20), child: CircularProgressIndicator()),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _providerBtn(IconData icon, String label, VoidCallback onTap) {
    return ElevatedButton.icon(onPressed: onTap, icon: Icon(icon), label: Text(label), style: ElevatedButton.styleFrom(minimumSize: const Size(260, 50)));
  }
}
