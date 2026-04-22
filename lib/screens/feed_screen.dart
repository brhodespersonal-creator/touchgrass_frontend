import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List _feed = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  Future<void> _loadFeed() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt') ?? '';
    final data = await ApiService.getFeed(token);
    setState(() {
      _feed = data;
      _loading = false;
    });
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'habit':    return Icons.check_circle;
      case 'quest':    return Icons.military_tech;
      case 'level_up': return Icons.trending_up;
      case 'social':   return Icons.people;
      default:         return Icons.notifications;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'habit':    return Colors.green;
      case 'quest':    return Colors.amber;
      case 'level_up': return Colors.purple;
      case 'social':   return Colors.blue;
      default:         return Colors.grey;
    }
  }

  String _timeAgo(String isoString) {
    final dt = DateTime.tryParse(isoString);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1)  return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24)   return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Feed'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadFeed,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _feed.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.feed_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'Nothing here yet',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Complete habits and add friends\nto see activity here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadFeed,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _feed.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final item = _feed[index];
                      final type = item['type'] ?? 'general';
                      final isYou = item['isYou'] == true;
                      final username = item['username'] ?? 'Someone';
                      final message = item['message'] ?? '';
                      final timeAgo = _timeAgo(item['createdAt'] ?? '');

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _colorForType(type).withOpacity(0.15),
                          child: Icon(
                            _iconForType(type),
                            color: _colorForType(type),
                            size: 22,
                          ),
                        ),
                        title: RichText(
                          text: TextSpan(
                            style: DefaultTextStyle.of(context).style,
                            children: [
                              TextSpan(
                                text: isYou ? 'You' : username,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const TextSpan(text: ' '),
                              TextSpan(text: message),
                            ],
                          ),
                        ),
                        subtitle: Text(
                          timeAgo,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
