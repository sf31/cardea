import 'package:flutter/foundation.dart';

import 'sync_api.dart';

/// An invitation to join a household, shared as
/// `cardea-sync://link?server=<base URL>&code=<code>` by QR or link.
class Invitation {
  static const scheme = 'cardea-sync';
  static const host = 'link';

  /// Server base URL, without `/v1`.
  final Uri serverUrl;
  final String code;

  const Invitation({required this.serverUrl, required this.code});

  Uri toUri() => Uri(
    scheme: scheme,
    host: host,
    queryParameters: {'server': serverUrl.toString(), 'code': code},
  );

  /// Reads an invitation link, or returns `null` for anything else.
  ///
  /// Also accepts the path and query alone (`/?server=…&code=…`), the form
  /// some platforms pass to Flutter when the app is opened by a link.
  static Invitation? tryParse(String text, {bool allowHttp = kDebugMode}) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null) return null;
    final isLink =
        uri.scheme == scheme && uri.host == host ||
        uri.scheme.isEmpty && uri.host.isEmpty;
    if (!isLink) return null;

    final server = uri.queryParameters['server'];
    final code = uri.queryParameters['code']?.trim().toUpperCase();
    if (server == null || code == null || code.isEmpty) return null;
    try {
      return Invitation(
        serverUrl: parseServerUrl(server, allowHttp: allowHttp),
        code: code,
      );
    } on FormatException {
      return null;
    }
  }
}
