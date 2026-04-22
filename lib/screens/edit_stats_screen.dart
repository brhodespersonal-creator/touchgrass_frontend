import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EditStatsScreen extends StatefulWidget {
  const EditStatsScreen({super.key});

  @override
  State<EditStatsScreen> createState() => _EditStatsScreenState();
}

class _EditStatsScreenState extends State<EditStatsScreen> {
  final weightController = TextEditingController();
  final heightController = TextEditingController();
  String selectedGoal = "Maintain";
  String _userId = '';

  @override
  void initState() {
    super.initState();
    loadExisting();
  }

  @override
  void dispose() {
    weightController.dispose();
    heightController.dispose();
    super.dispose();
  }

  Future<void> loadExisting() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    setState(() {
      _userId = userId;
      final weight = prefs.getDouble('${userId}_weight');
      final height = prefs.getDouble('${userId}_height');
      selectedGoal = prefs.getString('${userId}_goal') ?? "Maintain";

      if (weight != null) weightController.text = weight.toString();
      if (height != null) heightController.text = height.toString();
    });
  }

  Future<void> saveData() async {
    final weight = double.tryParse(weightController.text);
    final height = double.tryParse(heightController.text);

    if (weight == null || height == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Enter valid numbers")));
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('${_userId}_weight', weight);
    await prefs.setDouble('${_userId}_height', height);
    await prefs.setString('${_userId}_goal', selectedGoal);

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Saved successfully")));

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Stats")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: weightController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Weight (kg)"),
            ),
            TextField(
              controller: heightController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Height (m)"),
            ),
            DropdownButtonFormField<String>(
              value: selectedGoal,
              items: ["Cutting", "Maintain", "Bulking"]
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (value) => setState(() => selectedGoal = value!),
              decoration: const InputDecoration(labelText: "Goal"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: saveData, child: const Text("Save")),
          ],
        ),
      ),
    );
  }
}
