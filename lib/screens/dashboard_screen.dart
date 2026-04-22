import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:touchgrass_frontend/screens/habits_screen.dart';
import 'package:touchgrass_frontend/screens/leaderboard_screen.dart';
import 'package:touchgrass_frontend/screens/login_screen.dart';
import 'profile_screen.dart';
import '../services/api_service.dart';
import 'package:touchgrass_frontend/screens/create_habit_screen.dart';
import 'package:touchgrass_frontend/screens/edit_stats_screen.dart';
import 'feed_screen.dart';
import 'quests_screen.dart';

//////////////////////////
// DASHBOARD
//////////////////////////

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int xp = 0;
  String username = '';
  int level = 1;
  int streak = 0;

  double weight = 70;
  double height = 1.7;

  double waterIntake = 0;
  double proteinIntake = 0;

  String goal = "Maintain";

  Map<String, double> getDailyTargets() {
    double waterTarget;
    double proteinTarget;

    switch (goal) {
      case "Cutting":
        waterTarget = weight * 0.04;
        proteinTarget = weight * 2.2;
        break;

      case "Bulking":
        waterTarget = weight * 0.035;
        proteinTarget = weight * 1.8;
        break;

      default: // Maintain
        waterTarget = weight * 0.033;
        proteinTarget = weight * 1.6;
    }

    return {"water": waterTarget, "protein": proteinTarget};
  }

  List habits = [];

  @override
  void initState() {
    super.initState();
    refreshAll();
  }

  Future<void> refreshAll() async {
    await loadUserData();
    await fetchUserStats();
    await fetchHabits();
  }

  Future<void> loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    setState(() {
      weight = prefs.getDouble('${userId}_weight') ?? 70;
      height = prefs.getDouble('${userId}_height') ?? 1.7;
      goal = prefs.getString('${userId}_goal') ?? "Maintain";
      username = prefs.getString('username') ?? '';
    });
  }

  Future<void> fetchUserStats() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt') ?? '';

    final user = await ApiService.getMe(token);
    if (user != null) {
      setState(() {
        xp = user['xp'] ?? 0;
        level = user['level'] ?? 1;
        streak = user['streak'] ?? 0;
        waterIntake = (user['waterIntake'] ?? 0).toDouble();
        proteinIntake = (user['proteinIntake'] ?? 0).toDouble();
      });
    }
  }

  Future<void> updateDaily({double water = 0, double protein = 0}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt');

    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/habits/update-daily'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'water': water, 'protein': protein}),
    );

    final data = jsonDecode(response.body);

    setState(() {
      waterIntake = (data['water'] ?? 0).toDouble();
      proteinIntake = (data['protein'] ?? 0).toDouble();
    });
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

    final data = jsonDecode(response.body);

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(data['message'])));

    await refreshAll();
  }

  double calculateBMI(double weight, double height) {
    return weight / (height * height);
  }

  double calculateCalories(double weight, double height) {
    return (10 * weight) + (6.25 * (height * 100)) - (5 * 25) + 5;
  }

  double calculateProtein() {
    if (goal == "Cutting") return weight * 2.2;
    if (goal == "Bulking") return weight * 2.0;
    return weight * 1.8; // Maintain
  }

  double calculateWater() {
    double base = weight * 0.035;

    if (goal == "Cutting") return base + 0.5;
    if (goal == "Bulking") return base + 0.3;
    return base;
  }

  double creatineAmount() {
    return 5;
  }

  double progress() {
    if (level == 0) return 0;
    return (xp % 100) / 100;
  }

  @override
  Widget build(BuildContext context) {
    double bmi = calculateBMI(weight, height);
    final targets = getDailyTargets();
    double waterTarget = targets["water"]!;
    double proteinTarget = targets["protein"]!;
    double maintenanceCalories = calculateCalories(weight, height);

    double targetCalories;

    if (goal == "Cutting") {
      targetCalories = maintenanceCalories - 500;
    } else if (goal == "Bulking") {
      targetCalories = maintenanceCalories + 300;
    } else {
      targetCalories = maintenanceCalories;
    }

    double creatine = creatineAmount();

    final activeHabits = habits.where((h) => h['completed'] != true).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text("Welcome $username"),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('jwt');

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateHabitScreen()),
          );
          refreshAll();
        },
      ),

      body: RefreshIndicator(
        onRefresh: refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 20),

            /// XP CARD
            Card(
              elevation: 5,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text("Level $level", style: const TextStyle(fontSize: 22)),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(value: progress()),
                    const SizedBox(height: 10),
                    Text("XP: $xp | Streak: $streak"),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// HABITS (TAP TO COMPLETE)
            if (activeHabits.isNotEmpty) ...[
              const Text(
                "Today's Habits",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),

              ...activeHabits.map((habit) {
                return Card(
                  child: ListTile(
                    title: Text(habit['name']),
                    subtitle: Text("Difficulty: ${habit['difficulty']}"),
                    trailing: const Icon(Icons.check),
                    onTap: () => completeHabit(habit['id']),
                  ),
                );
              }),
              const SizedBox(height: 20),
            ],

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
              child: const Text("Profile"),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HabitsScreen()),
                );
                refreshAll();
              },
              child: const Text("Completed Habits"),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
                );
              },
              child: const Text("Leaderboard"),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FeedScreen()),
                );
              },
              child: const Text("Activity Feed"),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const QuestsScreen()),
                );
              },
              child: const Text("Quests"),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EditStatsScreen()),
                );
                await loadUserData(); // refresh stats after edit
              },
              child: const Text("Edit Stats"),
            ),

            const SizedBox(height: 20),
            const Text(
              "Daily Progress",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            /// WATER PROGRESS
            Text(
              "Water: ${waterIntake.toStringAsFixed(2)}L / ${waterTarget.toStringAsFixed(2)}L",
            ),
            LinearProgressIndicator(
              value: (waterIntake / waterTarget).clamp(0, 1),
            ),

            const SizedBox(height: 10),

            /// WATER CONTROLS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ElevatedButton(
                  onPressed: () => updateDaily(water: -0.25),
                  child: const Text("-0.25L"),
                ),
                ElevatedButton(
                  onPressed: () => updateDaily(water: 0.25),
                  child: const Text("+0.25L"),
                ),
                ElevatedButton(
                  onPressed: () => updateDaily(water: 0.5),
                  child: const Text("+0.5L"),
                ),
              ],
            ),

            const SizedBox(height: 10),

            /// PROTEIN PROGRESS
            Text(
              "Protein: ${proteinIntake.toStringAsFixed(0)}g / ${proteinTarget.toStringAsFixed(0)}g",
            ),
            LinearProgressIndicator(
              value: (proteinIntake / proteinTarget).clamp(0, 1),
            ),

            const SizedBox(height: 10),

            /// PROTEIN CONTROLS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ElevatedButton(
                  onPressed: () => updateDaily(protein: -10),
                  child: const Text("-10g"),
                ),
                ElevatedButton(
                  onPressed: () => updateDaily(protein: 10),
                  child: const Text("+10g"),
                ),
                ElevatedButton(
                  onPressed: () => updateDaily(protein: 25),
                  child: const Text("+25g"),
                ),
              ],
            ),

            /// BMI + CALORIES
            Card(
              elevation: 5,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "BMI: ${bmi.toStringAsFixed(2)}",
                      style: const TextStyle(fontSize: 20),
                    ),
                    const SizedBox(height: 10),
                    Text("Goal: $goal", style: const TextStyle(fontSize: 20)),
                    const SizedBox(height: 15),

                    const Text(
                      "Daily Targets:",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text("Protein: ${proteinTarget.toStringAsFixed(0)} g"),
                    Text("Water: ${waterTarget.toStringAsFixed(1)} L"),
                    Text("Creatine: ${creatine.toStringAsFixed(0)} g"),

                    const SizedBox(height: 10),

                    Text(
                      "$goal Calories: ${targetCalories.toStringAsFixed(0)} kcal",
                      style: const TextStyle(fontSize: 16),
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      "⚠️ BMI is a rough estimate and may not be accurate.",
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
