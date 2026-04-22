import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import 'friends_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String username = '';
  double weight = 0;
  double height = 0;
  String goal = '';
  String _userId = '';
  List achievements = [];

  // Privacy toggles
  bool _showWeight = true;
  bool _showHeight = true;
  bool _showBMI    = true;

  final TextEditingController _friendUsernameController = TextEditingController();
  bool _sendingRequest = false;

  @override
  void initState() {
    super.initState();
    loadAll();
  }

  @override
  void dispose() {
    _friendUsernameController.dispose();
    super.dispose();
  }

  Future<void> loadAll() async {
    await loadProfile();
    await fetchAchievements();
  }

  Future<void> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    setState(() {
      _userId      = userId;
      username     = prefs.getString('username') ?? '';
      weight       = prefs.getDouble('${userId}_weight') ?? 0;
      height       = prefs.getDouble('${userId}_height') ?? 0;
      goal         = prefs.getString('${userId}_goal') ?? 'Maintain';
      _showWeight  = prefs.getBool('${userId}_showWeight') ?? true;
      _showHeight  = prefs.getBool('${userId}_showHeight') ?? true;
      _showBMI     = prefs.getBool('${userId}_showBMI') ?? true;
    });
  }

  Future<void> _saveToggle(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${_userId}_$key', value);
  }

  Future<void> fetchAchievements() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt');

    final response = await http.get(
      Uri.parse('${ApiService.baseUrl}/achievements'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      setState(() {
        achievements = jsonDecode(response.body);
      });
    }
  }

  double get _bmi => (height > 0) ? weight / (height * height) : 0;

  Future<void> _sendFriendRequestByUsername() async {
    final targetUsername = _friendUsernameController.text.trim();
    if (targetUsername.isEmpty) return;

    setState(() => _sendingRequest = true);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt') ?? '';

    final result = await ApiService.sendFriendRequestByUsername(targetUsername, token);
    setState(() => _sendingRequest = false);

    if (!mounted) return;

    final success = result['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Friend request sent to $targetUsername!'
            : result['message'] ?? 'Failed to send request.'),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );

    if (success) _friendUsernameController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profile")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            Text("Username: $username", style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 10),

            // Body measurements — shown conditionally
            if (_showWeight)
              Text("Weight: ${weight.toStringAsFixed(1)} kg"),
            if (_showHeight)
              Text("Height: ${height.toStringAsFixed(2)} m"),
            if (_showBMI && height > 0)
              Text("BMI: ${_bmi.toStringAsFixed(1)}"),
            Text("Goal: $goal"),

            const SizedBox(height: 20),

            // Privacy toggles
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Display Settings",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text("Show Weight"),
                      value: _showWeight,
                      onChanged: (v) {
                        setState(() => _showWeight = v);
                        _saveToggle('showWeight', v);
                      },
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text("Show Height"),
                      value: _showHeight,
                      onChanged: (v) {
                        setState(() => _showHeight = v);
                        _saveToggle('showHeight', v);
                      },
                    ),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text("Show BMI"),
                      value: _showBMI,
                      onChanged: (v) {
                        setState(() => _showBMI = v);
                        _saveToggle('showBMI', v);
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            const Divider(),

            // Add Friend by Username
            const SizedBox(height: 16),
            const Text(
              "Add Friend",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _friendUsernameController,
                    decoration: const InputDecoration(
                      hintText: 'Enter username',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendFriendRequestByUsername(),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: _sendingRequest ? null : _sendFriendRequestByUsername,
                  icon: _sendingRequest
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.person_add),
                  label: const Text('Send'),
                ),
              ],
            ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FriendsScreen()),
                ),
                icon: const Icon(Icons.people),
                label: const Text('View Friends & Requests'),
              ),
            ),

            const SizedBox(height: 30),
            const Divider(),
            const SizedBox(height: 10),

            const Text(
              "Achievements",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            if (achievements.isEmpty)
              const Text("No achievements unlocked yet"),

            ...achievements.map((a) {
              final achievement = a['achievement'];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.emoji_events, color: Colors.amber),
                  title: Text(achievement['name']),
                  subtitle: Text(achievement['description']),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
