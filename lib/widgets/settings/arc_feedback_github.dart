import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

class ArcFeedbackException implements Exception {
  const ArcFeedbackException(this.message);
  final String message;
}

class ArcFeedbackGitHub {
  static const clientId = String.fromEnvironment('ARC_FEEDBACK_GITHUB_CLIENT_ID');
  static const repository = 'ashikfaisal123/arclauncher-2.0';
  static const _timeout = Duration(seconds: 15);
  static String? _token;

  static Future<Map<String, dynamic>> _deviceRequest(
    String endpoint, Map<String, String> parameters,
  ) async {
    final response = await http.post(
      Uri.https('github.com', endpoint),
      headers: {'Accept': 'application/json'},
      body: {'client_id': clientId, ...parameters},
    ).timeout(_timeout);
    if (response.statusCode != 200) {
      throw const ArcFeedbackException('GitHub sign-in is unavailable. Try again in a moment.');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  static Future<bool> authorize({
    required void Function(String code) showCode,
    required bool Function() isActive,
  }) async {
    if (_token != null) return isActive();
    final session = await _deviceRequest('/login/device/code', {});
    final userCode = session['user_code'];
    final deviceCode = session['device_code'];
    final lifetime = session['expires_in'];
    final interval = session['interval'];
    if (userCode is! String || deviceCode is! String || lifetime is! int ||
        interval is! int || session['verification_uri'] != 'https://github.com/login/device') {
      throw const ArcFeedbackException('GitHub device sign-in is unavailable for this build.');
    }
    if (!isActive()) return false;
    showCode(userCode);
    var wait = Duration(seconds: max(interval, 5));
    final elapsed = Stopwatch()..start();
    final validity = Duration(seconds: lifetime);
    while (isActive() && elapsed.elapsed + wait < validity) {
      await Future<void>.delayed(wait);
      if (!isActive()) return false;
      final reply = await _deviceRequest('/login/oauth/access_token', {
        'device_code': deviceCode,
        'grant_type': 'urn:ietf:params:oauth:grant-type:device_code',
      });
      if (!isActive()) return false;
      final token = reply['access_token'];
      if (token is String && token.isNotEmpty) {
        _token = token;
        return true;
      }
      switch (reply['error']) {
        case 'authorization_pending':
          continue;
        case 'slow_down':
          wait += const Duration(seconds: 5);
          continue;
        case 'expired_token':
          throw const ArcFeedbackException('The GitHub sign-in code expired. Try again.');
        default:
          throw const ArcFeedbackException('GitHub sign-in was interrupted. Your draft is still here.');
      }
    }
    if (!isActive()) return false;
    throw const ArcFeedbackException('The GitHub sign-in code expired. Try again.');
  }

  static Future<int> createIssue(String title, String body) async {
    final token = _token;
    if (token == null) throw const ArcFeedbackException('Sign in to GitHub to send your message.');
    final response = await http.post(
      Uri.https('api.github.com', '/repos/$repository/issues'),
      headers: {
        'Accept': 'application/vnd.github+json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'title': title, 'body': body}),
    ).timeout(_timeout);
    if (response.statusCode == 401) {
      _token = null;
      throw const ArcFeedbackException('Your GitHub session expired. Select Send to sign in again.');
    }
    if (response.statusCode == 403 || response.statusCode == 404) {
      throw const ArcFeedbackException('GitHub denied access to the issue tracker. Check your Arc GitHub App access.');
    }
    if (response.statusCode != 201) {
      throw const ArcFeedbackException('GitHub did not confirm the ticket. Check the issue tracker before retrying.');
    }
    final number = (jsonDecode(response.body) as Map<String, dynamic>)['number'];
    if (number is! int || number <= 0) {
      throw const ArcFeedbackException('GitHub accepted your message but did not return a ticket number.');
    }
    return number;
  }
}
