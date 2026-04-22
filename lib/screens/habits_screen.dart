import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:touchgrass_frontend/screens/create_habit_screen.dart';
import '../services/api_service.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  List habits = [];

  @override
  void initState() {
    super.initState();
    fetchHabits();
  }

  Future<void> fetchHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt');

    final response = await http.get(
      Uri.parse('${ApiService.baseUrl}/habits'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      setState(() {
        habits = jsonDecode(response.body);
      });
    }
  }

  Future<void> completeHabit(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt');

    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/habits/complete'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'habitId': id}),
    );

    if (!mounted) return;

    final data = jsonDecode(response.body);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(data['message'])),
    );

    fetchHabits();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Habits")),
      body: ListView.builder(
        itemCount: habits.length,
        itemBuilder: (context, index) {
          final habit = habits[index];
          final completed = habit['completed'] == true;

          return Card(
            margin: const EdgeInsets.all(10),
            child: ListTile(
              title: Text(habit['name']),
              subtitle: Text("Difficulty: ${habit['difficulty']}"),
              trailing: ElevatedButton(
                onPressed: completed ? null : () => completeHabit(habit['id']),
                child: Text(completed ? "Done" : "Complete"),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateHabitScreen()),
          );
          fetchHabits();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
