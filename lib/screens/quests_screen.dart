import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class QuestsScreen extends StatefulWidget {
  const QuestsScreen({super.key});

  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  List _quests = [];
  bool _loading = true;
  String _token = '';

  @override
  void initState() {
    super.initState();
    _loadQuests();
  }

  Future<void> _loadQuests() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('jwt') ?? '';
    final data = await ApiService.getQuests(_token);
    setState(() {
      _quests = data;
      _loading = false;
    });
  }

  Future<void> _claim(String userQuestId, String questName) async {
    final result = await ApiService.claimQuest(userQuestId, _token);
    if (!mounted) return;

    if (result['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Reward claimed!'),
          backgroundColor: Colors.green,
        ),
      );
      await _loadQuests();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Could not claim reward.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'complete_habits': return Icons.check_circle_outline;
      case 'streak':          return Icons.local_fire_department;
      case 'add_friends':     return Icons.people_outline;
      default:                return Icons.military_tech;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'complete_habits': return Colors.green;
      case 'streak':          return Colors.orange;
      case 'add_friends':     return Colors.blue;
      default:                return Colors.purple;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Group by claimed/claimable/in-progress
    final inProgress = _quests.where((q) => !q['completed'] && !q['claimed']).toList();
    final claimable  = _quests.where((q) =>  q['completed'] && !q['claimed']).toList();
    final done       = _quests.where((q) =>  q['claimed']).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Quests')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadQuests,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (claimable.isNotEmpty) ...[
                    _sectionHeader('Ready to Claim 🎁', Colors.amber),
                    ...claimable.map((q) => _buildQuestCard(q, claimable: true)),
                    const SizedBox(height: 16),
                  ],
                  if (inProgress.isNotEmpty) ...[
                    _sectionHeader('In Progress', Colors.blue),
                    ...inProgress.map((q) => _buildQuestCard(q, claimable: false)),
                    const SizedBox(height: 16),
                  ],
                  if (done.isNotEmpty) ...[
                    _sectionHeader('Completed ✅', Colors.grey),
                    ...done.map((q) => _buildQuestCard(q, claimable: false, claimed: true)),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Widget _buildQuestCard(Map q, {required bool claimable, bool claimed = false}) {
    final quest = q['quest'] as Map? ?? {};
    final type = quest['type'] ?? 'general';
    final target = (quest['target'] ?? 1) as num;
    final progress = (q['progress'] ?? 0) as num;
    final xpReward = quest['xpReward'] ?? 0;
    final progressRatio = (progress / target).clamp(0.0, 1.0).toDouble();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_iconForType(type), color: _colorForType(type), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    quest['name'] ?? 'Quest',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: claimed ? Colors.grey : null,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(claimed ? 0.2 : 0.9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '+$xpReward XP',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: claimed ? Colors.grey : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              quest['description'] ?? '',
              style: TextStyle(color: claimed ? Colors.grey : Colors.black87),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progressRatio,
                      minHeight: 8,
                      backgroundColor: Colors.grey.shade200,
                      color: claimed
                          ? Colors.grey
                          : claimable
                              ? Colors.amber
                              : _colorForType(type),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${progress.toInt()} / ${target.toInt()}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            if (claimable) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _claim(q['id'], quest['name'] ?? ''),
                  icon: const Icon(Icons.card_giftcard),
                  label: const Text('Claim Reward'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
