import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// This device's link to a household account on a sync server.
class SyncSession {
  /// Server base URL, without `/v1`.
  final Uri serverUrl;
  final String token;
  final String deviceId;
  final String deviceName;

  /// The account email used to join, or `null` when it is not known.
  final String? email;

  const SyncSession({
    required this.serverUrl,
    required this.token,
    required this.deviceId,
    required this.deviceName,
    this.email,
  });

  Map<String, Object?> toJson() => {
    'serverUrl': serverUrl.toString(),
    'token': token,
    'deviceId': deviceId,
    'deviceName': deviceName,
    'email': email,
  };

  factory SyncSession.fromJson(Map<String, dynamic> json) {
    final serverUrl = json['serverUrl'];
    final token = json['token'];
    final deviceId = json['deviceId'];
    final deviceName = json['deviceName'];
    final email = json['email'];
    if (serverUrl is! String ||
        token is! String ||
        deviceId is! String ||
        deviceName is! String ||
        (email != null && email is! String)) {
      throw const FormatException('Invalid sync session.');
    }
    return SyncSession(
      serverUrl: Uri.parse(serverUrl),
      token: token,
      deviceId: deviceId,
      deviceName: deviceName,
      email: email as String?,
    );
  }
}

/// Keeps the session in the platform keystore (Android Keystore, iOS
/// Keychain), since its token grants access to the household's data.
class SyncSessionStore {
  static const _sessionKey = 'syncSession';

  // The iOS Keychain survives reinstalling the app while shared preferences
  // do not, so this marker tells a stored session from a leftover one.
  static const _markerKey = 'syncSessionStored';

  final FlutterSecureStorage _secure;

  SyncSessionStore([FlutterSecureStorage? secure])
    : _secure = secure ?? const FlutterSecureStorage();

  /// The stored session, or `null`. A leftover or unreadable session, for
  /// example after restoring a backup on a new phone, is removed.
  Future<SyncSession?> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      if (prefs.getBool(_markerKey) != true) {
        await _secure.delete(key: _sessionKey);
        return null;
      }
      final raw = await _secure.read(key: _sessionKey);
      if (raw == null) return null;
      return SyncSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> save(SyncSession session) async {
    await _secure.write(key: _sessionKey, value: jsonEncode(session.toJson()));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_markerKey, true);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_markerKey);
    try {
      await _secure.delete(key: _sessionKey);
    } catch (_) {
      // Without the marker the session is ignored and removed on next load.
    }
  }
}
