import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import 'other_user_profile_screen.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List users = [];
  String? currentUserId;

  @override
  void initState() {
    super.initState();
    loadCurrentUser();
    fetchLeaderboard();
  }

  Future<void> loadCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentUserId = prefs.getString('userId');
    });
  }

  Future<void> fetchLeaderboard() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt') ?? '';

    final response = await http.get(
      Uri.parse('${ApiService.baseUrl}/habits/leaderboard'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      setState(() {
        users = jsonDecode(response.body);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Leaderboard")),
      body: ListView.builder(
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          final isCurrentUser = user['id'] == currentUserId;

          return ListTile(
            leading: Text(
              "#${index + 1}",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            title: Text(
              user['username'] ?? 'User',
              style: TextStyle(
                fontWeight:
                    isCurrentUser ? FontWeight.bold : FontWeight.normal,
                color: isCurrentUser
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
            ),
            subtitle: Text("XP: ${user['xp']}"),
            trailing: isCurrentUser
                ? const Chip(label: Text("You"))
                : const Icon(Icons.chevron_right),
            onTap: isCurrentUser
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OtherUserProfileScreen(
                          userId: user['id'],
                          username: user['username'],
                        ),
                      ),
                    );
                  },
          );
        },
      ),
    );
  }
}
