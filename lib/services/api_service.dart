import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../screens/login_screen.dart';

class ApiService {
  static const String baseUrl =
      'https://touchgrass-backend-production-0a75.up.railway.app';

  // ─── Auth helpers ──────────────────────────────────────────

  // Called whenever a 401 is received — clears token and boots to login
  static Future<void> _handleUnauthorized() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt');
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // ─── Request wrappers ──────────────────────────────────────

  static Future<http.Response> _get(String path, String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 401) await _handleUnauthorized();
    return response;
  }

  static Future<http.Response> _post(
    String path,
    String token, {
    Map<String, dynamic>? body,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: body != null ? jsonEncode(body) : null,
    );
    if (response.statusCode == 401) await _handleUnauthorized();
    return response;
  }

  static Future<http.Response> _patch(String path, String token) async {
    final response = await http.patch(
      Uri.parse('$baseUrl$path'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 401) await _handleUnauthorized();
    return response;
  }

  // ─── Auth ─────────────────────────────────────────────────

  static Future<String?> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body)['access_token'];
    }
    return null;
  }

  // ─── Users ────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> getMe(String token) async {
    final response = await _get('/users/me', token);
    if (response.statusCode == 200) return jsonDecode(response.body);
    return null;
  }

  static Future<Map<String, dynamic>?> getUserProfile(
    String userId,
    String token,
  ) async {
    final response = await _get('/users/$userId', token);
    if (response.statusCode == 200) return jsonDecode(response.body);
    return null;
  }

  // ─── Friends ──────────────────────────────────────────────

  static Future<bool> sendFriendRequest(String receiverId, String token) async {
    final response = await _post(
      '/users/friend-request',
      token,
      body: {'receiverId': receiverId},
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  static Future<Map<String, dynamic>> sendFriendRequestByUsername(
    String username,
    String token,
  ) async {
    final response = await _post(
      '/users/friend-request/by-username',
      token,
      body: {'username': username},
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return {'success': true};
    }
    try {
      final body = jsonDecode(response.body);
      return {'success': false, 'message': body['message'] ?? 'Request failed'};
    } catch (_) {
      return {'success': false, 'message': 'Request failed'};
    }
  }

  static Future<List> getFriendRequests(String token) async {
    final response = await _get('/users/friend-requests', token);
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  static Future<bool> acceptFriendRequest(
    String requestId,
    String token,
  ) async {
    final response = await _patch(
      '/users/friend-request/$requestId/accept',
      token,
    );
    return response.statusCode == 200;
  }

  static Future<bool> rejectFriendRequest(
    String requestId,
    String token,
  ) async {
    final response = await _patch(
      '/users/friend-request/$requestId/reject',
      token,
    );
    return response.statusCode == 200;
  }

  static Future<List> getFriends(String token) async {
    final response = await _get('/users/friends', token);
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  // ─── Feed ─────────────────────────────────────────────────

  static Future<List> getFeed(String token) async {
    final response = await _get('/activity/feed', token);
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  // ─── Quests ───────────────────────────────────────────────

  static Future<List> getQuests(String token) async {
    final response = await _get('/quests', token);
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  static Future<Map<String, dynamic>> claimQuest(
    String userQuestId,
    String token,
  ) async {
    final response = await _post('/quests/$userQuestId/claim', token);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return {'success': true, ...jsonDecode(response.body)};
    }
    try {
      final body = jsonDecode(response.body);
      return {'success': false, 'message': body['message'] ?? 'Failed'};
    } catch (_) {
      return {'success': false, 'message': 'Failed'};
    }
  }
}
