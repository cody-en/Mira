import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  
  bool _isLoginMode = true;
  bool _showOtp = false;
  bool _isLoading = false;
  int _activeTab = 0; // 0: Email, 1: Phone

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _handleGoogle() async {
    setState(() => _isLoading = true);
    try { await context.read<AuthService>().signInWithGoogle(); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  void _handleApple() async {
    setState(() => _isLoading = true);
    try { await context.read<AuthService>().signInWithApple(); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  void _handleEmail() async {
    if (_emailCtrl.text.isEmpty || _passCtrl.text.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final s = context.read<AuthService>();
      if (_isLoginMode) await s.signInWithEmailPassword(_emailCtrl.text, _passCtrl.text);
      else await s.registerWithEmailPassword(_emailCtrl.text, _passCtrl.text);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e'), behavior: SnackBarBehavior.floating));
    } finally { if (mounted) setState(() => _isLoading = false); }
  }

  void _handlePhoneStep1() async {
    if (_phoneCtrl.text.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      await context.read<AuthService>().sendPhoneOtp('+84${_phoneCtrl.text}');
      setState(() => _showOtp = true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi gửi OTP: $e'), behavior: SnackBarBehavior.floating));
    } finally { if (mounted) setState(() => _isLoading = false); }
  }

  void _handlePhoneStep2() async {
    if (_otpCtrl.text.isEmpty) return;
    setState(() => _isLoading = true);
    try { await context.read<AuthService>().verifyPhoneOtp(_otpCtrl.text); }
    catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Mã OTP không đúng'), behavior: SnackBarBehavior.floating));
    } finally { if (mounted) setState(() => _isLoading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Nền Gradient hiện đại
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.deepPurple.shade900, Colors.indigo.shade900],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo với Animation nhẹ
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(seconds: 1),
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.scale(scale: value, child: child),
                      ),
                      child: const Icon(Icons.auto_awesome_outlined, size: 80, color: Colors.cyanAccent),
                    ),
                    const SizedBox(height: 4),
                    const Text('MIRA ASSISTANT', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 2.5)),
                    const SizedBox(height: 40),
                    
                    // Card tự động co giãn để fix lỗi overflow
                    Card(
                      elevation: 20,
                      shadowColor: Colors.black54,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Segmented Tab Selector
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16)),
                                child: Row(
                                  children: [
                                    _buildTabItem(0, 'Email'),
                                    _buildTabItem(1, 'Điện thoại'),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 30),
                              
                              // Chuyển đổi Form bằng AnimatedSwitcher
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 350),
                                transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
                                child: _activeTab == 0 ? _buildEmailForm() : _buildPhoneForm(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    const Text('Hoặc kết nối nhanh bằng', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 20),
                    
                    // Social Login Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _socialBtn(Icons.g_mobiledata, Colors.red, _handleGoogle),
                        if (Platform.isIOS || Platform.isMacOS) const SizedBox(width: 25),
                        if (Platform.isIOS || Platform.isMacOS) _socialBtn(Icons.apple, Colors.black, _handleApple),
                      ],
                    ),
                    
                    const SizedBox(height: 20),
                    TextButton(
                      onPressed: () => context.read<AuthService>().login(),
                      child: const Text('Dùng thử chế độ Khách', style: TextStyle(color: Colors.greenAccent, decoration: TextDecoration.underline, fontSize: 15)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Loading Overlay
          if (_isLoading) Container(
            color: Colors.black45,
            child: const Center(child: CircularProgressIndicator(color: Colors.cyanAccent, strokeWidth: 3)),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(int index, String label) {
    bool isActive = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() { _activeTab = index; _showOtp = false; }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isActive ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))] : [],
          ),
          child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? Colors.deepPurple : Colors.grey)),
        ),
      ),
    );
  }

  Widget _buildEmailForm() {
    return Column(
      key: const ValueKey('email_form'),
      children: [
        _buildTextField(_emailCtrl, 'Địa chỉ Email', Icons.alternate_email_rounded),
        const SizedBox(height: 18),
        _buildTextField(_passCtrl, 'Mật khẩu', Icons.lock_open_rounded, isObscure: true),
        const SizedBox(height: 30),
        _primaryBtn(_isLoginMode ? 'ĐĂNG NHẬP' : 'TẠO TÀI KHOẢN', _handleEmail),
        const SizedBox(height: 12),
        _modeToggleBtn(),
      ],
    );
  }

  Widget _buildPhoneForm() {
    return Column(
      key: const ValueKey('phone_form_root'),
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _showOtp ? Column(
            key: const ValueKey('otp_subform'),
            children: [
              const Text('Nhập mã OTP vừa được gửi', style: TextStyle(color: Colors.grey, fontSize: 14)),
              const SizedBox(height: 18),
              _buildTextField(_otpCtrl, '6 chữ số', Icons.verified_user_outlined, keyboardType: TextInputType.number),
              const SizedBox(height: 25),
              _primaryBtn('XÁC NHẬN OTP', _handlePhoneStep2),
              TextButton(onPressed: () => setState(() => _showOtp = false), child: const Text('Đổi số điện thoại', style: TextStyle(color: Colors.grey, fontSize: 13))),
            ],
          ) : Column(
            key: const ValueKey('phone_subform'),
            children: [
              _buildTextField(_phoneCtrl, 'Số điện thoại', Icons.phone_android_rounded, keyboardType: TextInputType.phone, prefixText: '+84 '),
              const SizedBox(height: 18),
              const Text('Mira sẽ gửi mã OTP qua tin nhắn SMS', style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 30),
              _primaryBtn('GỬI MÃ XÁC THỰC', _handlePhoneStep1),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String hint, IconData icon, {bool isObscure = false, TextInputType keyboardType = TextInputType.text, String? prefixText}) {
    return TextField(
      controller: ctrl,
      obscureText: isObscure,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        prefixText: prefixText,
        prefixIcon: Icon(icon, size: 20, color: Colors.deepPurple.shade200),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: Colors.grey.shade100)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Colors.deepPurple, width: 1.5)),
      ),
    );
  }

  Widget _primaryBtn(String label, VoidCallback onTap) {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(colors: [Colors.deepPurple, Colors.indigo]),
        boxShadow: [BoxShadow(color: Colors.deepPurple.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
        child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.2)),
      ),
    );
  }

  Widget _modeToggleBtn() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(_isLoginMode ? 'Mới sử dụng Mira?' : 'Đã có tài khoản?', style: const TextStyle(color: Colors.grey, fontSize: 14)),
        TextButton(
          onPressed: () => setState(() => _isLoginMode = !_isLoginMode),
          child: Text(_isLoginMode ? 'Đăng ký ngay' : 'Đăng nhập', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple)),
        ),
      ],
    );
  }

  Widget _socialBtn(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 65, height: 65,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 15, offset: const Offset(0, 8))],
        ),
        child: Icon(icon, size: 32, color: color),
      ),
    );
  }
}
