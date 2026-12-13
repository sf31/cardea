import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Close codes of `GET /v1/live` that need more than a reconnect.
abstract final class LiveCloseCode {
  static const unauthenticated = 4401;
  static const accountDeleted = 4410;
  static const tooManyConnections = 4429;
}

/// An open live connection: decoded server messages until it closes.
abstract class LiveConnection {
  /// Decoded JSON messages. Ends when the connection closes.
  Stream<Object?> get messages;

  /// The close code once [messages] has ended, if the server sent one.
  int? get closeCode;

  Future<void> close();
}

/// Opens a live connection for a server base URL and session token.
typedef LiveConnector =
    Future<LiveConnection> Function(Uri serverUrl, String token);

/// Opens `/v1/live` as a plain WebSocket with the session token header.
/// Throws [SocketException] or [WebSocketException] when it cannot connect.
Future<LiveConnection> connectLive(Uri serverUrl, String token) async {
  final url = serverUrl.replace(
    scheme: serverUrl.scheme == 'http' ? 'ws' : 'wss',
    pathSegments: [...serverUrl.pathSegments, 'v1', 'live'],
  );
  final socket = await WebSocket.connect(
    url.toString(),
    headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
  ).timeout(const Duration(seconds: 15));
  // Protocol pings keep the connection healthy; the app sends no messages.
  socket.pingInterval = const Duration(seconds: 30);
  return _WebSocketConnection(socket);
}

class _WebSocketConnection implements LiveConnection {
  _WebSocketConnection(this._socket);

  final WebSocket _socket;

  @override
  late final Stream<Object?> messages = _socket
      .where((data) => data is String)
      .map((data) => jsonDecode(data as String));

  @override
  int? get closeCode => _socket.closeCode;

  @override
  Future<void> close() => _socket.close();
}
