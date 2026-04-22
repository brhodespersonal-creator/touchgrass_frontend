import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class CreateHabitScreen extends StatefulWidget {
  const CreateHabitScreen({super.key});

  @override
  State<CreateHabitScreen> createState() => _CreateHabitScreenState();
}

class _CreateHabitScreenState extends State<CreateHabitScreen> {
  final nameController = TextEditingController();
  final difficultyController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    difficultyController.dispose();
    super.dispose();
  }

  Future<void> createHabit() async {
    final name = nameController.text.trim();
    final difficultyText = difficultyController.text.trim();

    if (name.isEmpty || difficultyText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("All fields are required")),
      );
      return;
    }

    final difficulty = int.tryParse(difficultyText);
    if (difficulty == null || difficulty < 1 || difficulty > 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Difficulty must be between 1 and 3")),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt');

    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/habits'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'name': name, 'difficulty': difficulty}),
    );

    if (!mounted) return;

    if (response.statusCode == 200 || response.statusCode == 201) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Habit created")),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${response.body}")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Habit")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: "Habit Name"),
              textInputAction: TextInputAction.next,
            ),
            TextField(
              controller: difficultyController,
              decoration: const InputDecoration(labelText: "Difficulty (1-3)"),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => createHabit(),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: createHabit, child: const Text("Create")),
          ],
        ),
      ),
    );
  }
}
