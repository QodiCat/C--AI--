import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthSession {
  static const _tokenKey = 'access_token';
  static const _accountKey = 'image_account';
  static String? token;
  static String? _account;

  static String _digest(String value) =>
      sha256.convert(utf8.encode(value)).toString();

  // Older sessions may have no user id. Never share an anonymous account key.
  static String get imageScope => _account ?? 'session:${_digest(token ?? '')}';

  static Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString(_tokenKey);
    final saved = prefs.getString(_accountKey);
    final prefix = '${_digest(token ?? '')}:';
    _account = token != null && saved != null && saved.startsWith(prefix)
        ? saved.substring(prefix.length)
        : null;
  }

  static Future<void> save(String value, {String? userId}) async {
    token = value;
    _account =
        userId == null || userId.isEmpty ? null : 'user:${_digest(userId)}';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, value);
    if (_account == null) {
      await prefs.remove(_accountKey);
    } else {
      await prefs.setString(_accountKey, '${_digest(value)}:$_account');
    }
  }

  static Future<void> clear() async {
    token = null;
    _account = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_accountKey);
  }
}
