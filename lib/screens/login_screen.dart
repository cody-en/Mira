import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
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
  }
}
