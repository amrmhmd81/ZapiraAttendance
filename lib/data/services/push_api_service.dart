import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Calls the free Cloudflare Worker push server (`cloudflare-worker/`) using
/// the caller's Firebase Auth ID token for authentication.
class PushApiService {
  PushApiService({
    String? baseUrl,
    FirebaseAuth? auth,
    http.Client? client,
  })  : _baseUrl = (baseUrl ?? _defaultBaseUrl).replaceAll(RegExp(r'/+$'), ''),
        _auth = auth ?? FirebaseAuth.instance,
        _client = client ?? http.Client();

  /// Live Cloudflare Worker URL (can be overridden via --dart-define=PUSH_API_BASE_URL=...)
  static const String _defaultBaseUrl = String.fromEnvironment(
    'PUSH_API_BASE_URL',
    defaultValue: 'https://zapira-attendance-push.zapira-attendance.workers.dev',
  );

  final String _baseUrl;
  final FirebaseAuth _auth;
  final http.Client _client;

  bool get isConfigured => _baseUrl.isNotEmpty;

  Future<void> notifyJoinRequest({required String groupId}) async {
    await _post('/api/notify/join-request', {'groupId': groupId});
  }

  Future<void> notifyJoinResult({
    required String groupId,
    required String targetUid,
    required String status,
  }) async {
    await _post('/api/notify/join-result', {
      'groupId': groupId,
      'targetUid': targetUid,
      'status': status,
    });
  }

  Future<void> notifyManualReminder({
    required String groupId,
    required String title,
    required String body,
    required String dateKey,
  }) async {
    await _post('/api/notify/reminder', {
      'groupId': groupId,
      'title': title,
      'body': body,
      'dateKey': dateKey,
    });
  }

  Future<void> _post(String path, Map<String, dynamic> payload) async {
    if (!isConfigured) return;
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null || token.isEmpty) return;

      final uri = Uri.parse('$_baseUrl$path');
      final res = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 8));

      if (res.statusCode >= 400) {
        debugPrint('PushApiService $path failed (${res.statusCode}): ${res.body}');
      }
    } catch (e) {
      // Never block primary Firestore actions if push delivery fails
      debugPrint('PushApiService $path error: $e');
    }
  }
}
