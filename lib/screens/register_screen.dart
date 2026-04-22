import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final emailController    = TextEditingController();
  final passwordController = TextEditingController();
  final usernameController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    usernameController.dispose();
    super.dispose();
  }

  Future<void> register() async {
    final email    = emailController.text.trim();
    final password = passwordController.text.trim();
    final username = usernameController.text.trim();

    if (username.isEmpty) {
      _snack("Username required");
      return;
    }
    if (username.length < 3) {
      _snack("Username must be at least 3 characters");
      return;
    }
    if (email.isEmpty || password.isEmpty) {
      _snack("All fields required");
      return;
    }
    if (!email.contains('@')) {
      _snack("Enter a valid email");
      return;
    }
    if (password.length < 6) {
      _snack("Password must be at least 6 characters");
      return;
    }

    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/auth/register'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'email': email,
        'password': password,
        'username': username,
      }),
    );

    if (!mounted) return;

    if (response.statusCode == 200 || response.statusCode == 201) {
      _snack("Account created — please log in");
      Navigator.pop(context);
    } else {
      try {
        final body = jsonDecode(response.body);
        _snack(body['message'] ?? "Registration failed");
      } catch (_) {
        _snack("Registration failed");
      }
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: usernameController,
              decoration: const InputDecoration(labelText: "Username"),
              textInputAction: TextInputAction.next,
            ),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: "Email"),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
            TextField(
              controller: passwordController,
              decoration: const InputDecoration(labelText: "Password"),
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => register(),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: register, child: const Text("Register")),
          ],
        ),
      ),
    );
  }
}
