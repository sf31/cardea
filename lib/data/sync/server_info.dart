/// The answer to `GET /v1/info`: what a sync server supports.
class ServerInfo {
  /// The only protocol this app speaks.
  static const supportedProtocolVersion = 1;

  final int protocolVersion;
  final String serverVersion;
  final bool registration;
  final bool emailVerification;
  final bool passwordReset;
  final int maxEntities;
  final int maxDevices;
  final int maxEditsPerRequest;
  final int maxRequestBytes;

  const ServerInfo({
    required this.protocolVersion,
    required this.serverVersion,
    required this.registration,
    required this.emailVerification,
    required this.passwordReset,
    required this.maxEntities,
    required this.maxDevices,
    required this.maxEditsPerRequest,
    required this.maxRequestBytes,
  });

  bool get isCompatible => protocolVersion == supportedProtocolVersion;

  /// Reads the response, ignoring unknown fields. Throws [FormatException]
  /// when a required field is missing or has the wrong type.
  factory ServerInfo.fromJson(Object? json) {
    final root = _object(json);
    final features = _object(root['features']);
    final limits = _object(root['limits']);
    return ServerInfo(
      protocolVersion: _int(root['protocolVersion'], min: 0),
      serverVersion: _string(root['serverVersion']),
      registration: _bool(features['registration']),
      emailVerification: _bool(features['emailVerification']),
      passwordReset: _bool(features['passwordReset']),
      maxEntities: _int(limits['maxEntities']),
      maxDevices: _int(limits['maxDevices']),
      maxEditsPerRequest: _int(limits['maxEditsPerRequest']),
      maxRequestBytes: _int(limits['maxRequestBytes']),
    );
  }

  static Map<String, dynamic> _object(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const FormatException('Expected an object.');
  }

  static int _int(Object? value, {int min = 1}) {
    if (value is int && value >= min) return value;
    throw const FormatException('Expected a positive integer.');
  }

  static String _string(Object? value) {
    if (value is String) return value;
    throw const FormatException('Expected a string.');
  }

  static bool _bool(Object? value) {
    if (value is bool) return value;
    throw const FormatException('Expected a boolean.');
  }
}
