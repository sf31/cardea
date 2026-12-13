import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'server_info.dart';
import 'sync_models.dart';

final cardeaServer = Uri.parse('https://cardea-api.fede.im');

/// Turns what the user typed into a sync server base URL, without `/v1`.
///
/// Adds `https://` when no scheme is given. Plain HTTP is accepted only in
/// debug builds, for a server on the developer's own machine.
Uri parseServerUrl(String input, {bool allowHttp = kDebugMode}) {
  var text = input.trim();
  if (text.isEmpty) throw const FormatException('Empty server address.');
  if (!text.contains('://')) text = 'https://$text';

  final uri = Uri.tryParse(text);
  if (uri == null ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    throw const FormatException('Invalid server address.');
  }
  if (uri.scheme != 'https' && !(allowHttp && uri.scheme == 'http')) {
    throw const FormatException('The server address must use HTTPS.');
  }

  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isNotEmpty && segments.last == 'v1') segments.removeLast();
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    pathSegments: segments,
  );
}

/// A failed call to the sync server.
///
/// [code] is the server's stable error code, or one of [unreachable] and
/// [invalidResponse] when no usable answer arrived.
class SyncApiException implements Exception {
  static const unreachable = 'unreachable';
  static const invalidResponse = 'invalid_response';

  final String code;
  final int? statusCode;
  final String? message;

  /// Seconds to wait before retrying, from `Retry-After` on a 429.
  final int? retryAfter;

  const SyncApiException(
    this.code, {
    this.statusCode,
    this.message,
    this.retryAfter,
  });

  @override
  String toString() => 'SyncApiException($statusCode $code)';
}

/// The session body returned by sign-in, registration or invitation claim.
class SessionGrant {
  final String token;
  final String deviceId;

  const SessionGrant({required this.token, required this.deviceId});
}

/// One linked installation, as listed by `GET /v1/devices`.
class SyncDevice {
  final String id;
  final String name;
  final int createdAt;
  final int lastActiveAt;

  const SyncDevice({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.lastActiveAt,
  });

  factory SyncDevice.fromJson(Object? json) {
    if (json is Map<String, dynamic>) {
      final id = json['id'];
      final name = json['name'];
      final createdAt = json['createdAt'];
      final lastActiveAt = json['lastActiveAt'];
      if (id is String &&
          name is String &&
          createdAt is int &&
          lastActiveAt is int) {
        return SyncDevice(
          id: id.toLowerCase(),
          name: name,
          createdAt: createdAt,
          lastActiveAt: lastActiveAt,
        );
      }
    }
    throw const FormatException('Invalid device.');
  }
}

/// A single-use invitation from `POST /v1/device-links`.
class DeviceLink {
  final String code;
  final int expiresAt;

  const DeviceLink({required this.code, required this.expiresAt});
}

/// A minimal JSON client for one sync server, following `docs/api-v1.md`
/// in the cardea-sync repository.
class SyncApi {
  static const _connectionTimeout = Duration(seconds: 15);
  static const _requestTimeout = Duration(seconds: 30);

  /// The server base URL, as returned by [parseServerUrl].
  final Uri baseUrl;
  final HttpClient _client;

  SyncApi(this.baseUrl)
    : _client = HttpClient()..connectionTimeout = _connectionTimeout;

  void close() => _client.close(force: true);

  Future<ServerInfo> getInfo() async {
    final body = await _send('GET', 'info');
    try {
      return ServerInfo.fromJson(body);
    } on FormatException {
      throw const SyncApiException(SyncApiException.invalidResponse);
    }
  }

  /// Starts a verified registration: the server emails a code. Returns when
  /// the code expires, in milliseconds since the epoch.
  Future<int> requestAccount(String email) async {
    final body = await _send('POST', 'accounts', body: {'email': email});
    return _readExpiresAt(body);
  }

  /// Registers directly, on servers without email verification.
  Future<SessionGrant> createAccount({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    final body = await _send(
      'POST',
      'accounts',
      body: {'email': email, 'password': password, 'deviceName': deviceName},
    );
    return _readSession(body);
  }

  /// Completes a verified registration with the emailed code.
  Future<SessionGrant> confirmAccount({
    required String email,
    required String code,
    required String password,
    required String deviceName,
  }) async {
    final body = await _send(
      'POST',
      'accounts/confirm',
      body: {
        'email': email,
        'code': code,
        'password': password,
        'deviceName': deviceName,
      },
    );
    return _readSession(body);
  }

  Future<SessionGrant> signIn({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    final body = await _send(
      'POST',
      'sessions',
      body: {'email': email, 'password': password, 'deviceName': deviceName},
    );
    return _readSession(body);
  }

  /// Ends this device's session on the server.
  Future<void> signOut(String token) async {
    await _send('DELETE', 'sessions/current', token: token);
  }

  /// Changes the household password. This session stays signed in.
  Future<void> changePassword(
    String token, {
    required String currentPassword,
    required String newPassword,
    required bool disconnectOthers,
  }) async {
    await _send(
      'PUT',
      'account/password',
      token: token,
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'disconnectOthers': disconnectOthers,
      },
    );
  }

  /// Starts an email change. Returns `null` when the server applied it at
  /// once, or when the emailed code expires, in milliseconds since the
  /// epoch, when the new address must be confirmed.
  Future<int?> changeEmail(
    String token, {
    required String email,
    required String password,
  }) async {
    final body = await _send(
      'PUT',
      'account/email',
      token: token,
      body: {'email': email, 'password': password},
    );
    return body == null ? null : _readExpiresAt(body);
  }

  /// Confirms a new address with the code emailed to it.
  Future<void> confirmEmail(
    String token, {
    required String email,
    required String code,
  }) async {
    await _send(
      'POST',
      'account/email/confirm',
      token: token,
      body: {'email': email, 'code': code},
    );
  }

  /// Deletes the household account and its synced data.
  Future<void> deleteAccount(String token, {required String password}) async {
    await _send(
      'DELETE',
      'account',
      token: token,
      body: {'password': password},
    );
  }

  /// Asks the server to email a password reset code.
  Future<void> requestPasswordReset(String email) async {
    await _send('POST', 'password-reset', body: {'email': email});
  }

  /// Sets a new password with the emailed code. Every session ends.
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _send(
      'POST',
      'password-reset/confirm',
      body: {'email': email, 'code': code, 'newPassword': newPassword},
    );
  }

  /// Every active session of the household, oldest first.
  Future<List<SyncDevice>> listDevices(String token) async {
    final body = await _send('GET', 'devices', token: token);
    final devices = body is Map<String, dynamic> ? body['devices'] : null;
    if (devices is! List) {
      throw const SyncApiException(SyncApiException.invalidResponse);
    }
    try {
      return devices.map(SyncDevice.fromJson).toList();
    } on FormatException {
      throw const SyncApiException(SyncApiException.invalidResponse);
    }
  }

  Future<void> renameCurrentDevice(String token, String name) async {
    await _send('PATCH', 'devices/current', token: token, body: {'name': name});
  }

  /// Disconnects another device of the household.
  Future<void> disconnectDevice(
    String token, {
    required String deviceId,
    required String password,
  }) async {
    await _send(
      'DELETE',
      'devices/${Uri.encodeComponent(deviceId)}',
      token: token,
      body: {'password': password},
    );
  }

  /// Disconnects every other device and cancels open invitations.
  Future<void> disconnectOtherDevices(
    String token, {
    required String password,
  }) async {
    await _send(
      'DELETE',
      'devices/others',
      token: token,
      body: {'password': password},
    );
  }

  /// Creates a single-use invitation for a new device.
  Future<DeviceLink> createDeviceLink(
    String token, {
    required String password,
  }) async {
    final body = await _send(
      'POST',
      'device-links',
      token: token,
      body: {'password': password},
    );
    if (body is Map<String, dynamic> && body['code'] is String) {
      return DeviceLink(
        code: body['code'] as String,
        expiresAt: _readExpiresAt(body),
      );
    }
    throw const SyncApiException(SyncApiException.invalidResponse);
  }

  /// Joins the household with an invitation code. Needs no session.
  Future<SessionGrant> claimDeviceLink({
    required String code,
    required String deviceName,
  }) async {
    final body = await _send(
      'POST',
      'device-links/claim',
      body: {'code': code, 'deviceName': deviceName},
    );
    return _readSession(body);
  }

  /// The household's complete current data.
  Future<SyncSnapshot> getState(String token) async {
    final body = await _send('GET', 'state', token: token);
    try {
      return SyncSnapshot.fromJson(body);
    } on FormatException {
      throw const SyncApiException(SyncApiException.invalidResponse);
    }
  }

  /// Uploads one batch of edits, in order.
  Future<EditResults> postEdits(String token, List<QueuedEdit> edits) async {
    final body = await _send(
      'POST',
      'edits',
      token: token,
      body: {'edits': edits.map((edit) => edit.toJson()).toList()},
    );
    try {
      return EditResults.fromJson(body);
    } on FormatException {
      throw const SyncApiException(SyncApiException.invalidResponse);
    }
  }

  static int _readExpiresAt(Object? body) {
    if (body is Map<String, dynamic>) {
      final expiresAt = body['expiresAt'];
      if (expiresAt is int && expiresAt >= 0) return expiresAt;
    }
    throw const SyncApiException(SyncApiException.invalidResponse);
  }

  static SessionGrant _readSession(Object? body) {
    if (body is Map<String, dynamic>) {
      final token = body['token'];
      final deviceId = body['deviceId'];
      if (token is String && token.isNotEmpty && deviceId is String) {
        return SessionGrant(token: token, deviceId: deviceId);
      }
    }
    throw const SyncApiException(SyncApiException.invalidResponse);
  }

  /// Sends a request to `/v1/<path>` and returns the decoded JSON body, or
  /// `null` for an empty body.
  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    String? token,
  }) async {
    final uri = baseUrl.replace(
      pathSegments: [...baseUrl.pathSegments, 'v1', ...path.split('/')],
    );

    final int status;
    final String text;
    final String? retryAfter;
    try {
      final request = await _client.openUrl(method, uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode(body)));
      }
      final response = await request.close().timeout(_requestTimeout);
      status = response.statusCode;
      retryAfter = response.headers.value(HttpHeaders.retryAfterHeader);
      text = await utf8.decoder.bind(response).join().timeout(_requestTimeout);
    } on SocketException {
      throw const SyncApiException(SyncApiException.unreachable);
    } on HandshakeException {
      throw const SyncApiException(SyncApiException.unreachable);
    } on HttpException {
      throw const SyncApiException(SyncApiException.unreachable);
    } on TimeoutException {
      throw const SyncApiException(SyncApiException.unreachable);
    } on FormatException {
      // The body was not valid UTF-8.
      throw SyncApiException(SyncApiException.invalidResponse);
    }

    Object? decoded;
    if (text.isNotEmpty) {
      try {
        decoded = jsonDecode(text);
      } on FormatException {
        throw SyncApiException(
          SyncApiException.invalidResponse,
          statusCode: status,
        );
      }
    }

    if (status >= 200 && status < 300) return decoded;
    throw _errorFrom(status, decoded, retryAfter);
  }

  static SyncApiException _errorFrom(
    int status,
    Object? body,
    String? retryAfter,
  ) {
    final error = body is Map<String, dynamic> ? body['error'] : null;
    final code = error is Map<String, dynamic> ? error['code'] : null;
    final message = error is Map<String, dynamic> ? error['message'] : null;
    return SyncApiException(
      code is String ? code : SyncApiException.invalidResponse,
      statusCode: status,
      message: message is String ? message : null,
      retryAfter: retryAfter == null ? null : int.tryParse(retryAfter.trim()),
    );
  }
}
