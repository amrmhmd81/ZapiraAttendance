import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../domain/utils/date_key_utils.dart';

enum NudgeResult { sent, cooldown, failed }

class DeviceLinkCodeResult {
  const DeviceLinkCodeResult({
    required this.code,
    required this.linkUrl,
    required this.expiresInSeconds,
  });

  final String code;
  final String linkUrl;
  final int expiresInSeconds;
}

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

  Future<NudgeResult> nudgeMember({
    required String groupId,
    required String targetUid,
    required String dateKey,
  }) async {
    if (!isConfigured) return NudgeResult.failed;
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null || token.isEmpty) return NudgeResult.failed;

      final uri = Uri.parse('$_baseUrl/api/notify/nudge');
      final res = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'groupId': groupId,
              'targetUid': targetUid,
              'dateKey': dateKey,
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 429) return NudgeResult.cooldown;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return NudgeResult.sent;
      }
      return NudgeResult.failed;
    } catch (e) {
      debugPrint('PushApiService nudgeMember error: $e');
      return NudgeResult.failed;
    }
  }

  Future<DeviceLinkCodeResult> createDeviceLinkCode() async {
    if (!isConfigured) {
      throw StateError('Push API base URL is not configured.');
    }
    final token = await _auth.currentUser?.getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('Not signed in.');
    }

    final uri = Uri.parse('$_baseUrl/api/auth/create-link-code');
    final res = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: '{}',
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError('Failed to create link code (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return DeviceLinkCodeResult(
      code: data['code'] as String,
      linkUrl: data['linkUrl'] as String,
      expiresInSeconds: (data['expiresInSeconds'] as num?)?.toInt() ?? 600,
    );
  }

  Future<String?> redeemDeviceLinkCode(String rawInput) async {
    if (!isConfigured) return null;
    final code = DateKeyUtils.extractLinkCode(rawInput);
    if (code.length < 6) return null;

    final uri = Uri.parse('$_baseUrl/api/auth/redeem-link-code');
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'code': code}),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      return null;
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return data['customToken'] as String?;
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
