import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/sync_session.dart';
import 'package:flutter/foundation.dart';

/// Creates an API client for a server base URL. The caller closes it.
typedef SyncApiFactory = SyncApi Function(Uri baseUrl);

/// Why the server ended this device's session.
enum SyncSessionEnd { revoked, accountDeleted }

/// Whether this device is linked to a household account.
class SyncAccountViewModel with ChangeNotifier {
  final SyncSessionStore _store;
  final SyncApiFactory apiFor;

  /// Clears sync bookkeeping when this device leaves the household.
  final Future<void> Function()? _onUnlinked;

  SyncSession? _session;
  bool _justRegistered = false;
  bool isLoading = true;

  /// Set when the server ended the session, until the user links again.
  SyncSessionEnd? sessionEnd;

  SyncAccountViewModel({
    required SyncSessionStore store,
    SyncApiFactory? api,
    Future<void> Function()? onUnlinked,
  }) : _store = store,
       apiFor = api ?? SyncApi.new,
       _onUnlinked = onUnlinked {
    load();
  }

  SyncSession? get session => _session;

  /// Fetches `GET /v1/info` from [baseUrl].
  Future<ServerInfo> fetchInfo(Uri baseUrl) async {
    final api = apiFor(baseUrl);
    try {
      return await api.getInfo();
    } finally {
      api.close();
    }
  }

  /// Only the first connection after successful registration can seed a
  /// household. Restoring a saved session never grants this permission.
  bool takeRegistration() {
    final registered = _justRegistered;
    _justRegistered = false;
    return registered;
  }

  Future<void> load() async {
    _justRegistered = false;
    isLoading = true;
    notifyListeners();
    _session = await _store.load();
    isLoading = false;
    notifyListeners();
  }

  /// Stores a session the server just granted.
  Future<void> signedIn({
    required Uri serverUrl,
    required SessionGrant grant,
    required String deviceName,
    String? email,
    bool createdHousehold = false,
  }) async {
    final session = SyncSession(
      serverUrl: serverUrl,
      token: grant.token,
      deviceId: grant.deviceId,
      deviceName: deviceName,
      email: email,
    );
    await _store.save(session);
    _session = session;
    _justRegistered = createdHousehold;
    sessionEnd = null;
    notifyListeners();
  }

  /// Runs an authenticated request. When the server says the session was
  /// revoked, expired or its account deleted, this device is unlinked
  /// (keeping local data) before the error is rethrown.
  Future<T> authenticated<T>(
    Future<T> Function(SyncApi api, String token) request,
  ) async {
    final session = _session;
    if (session == null) {
      throw const SyncApiException('unauthenticated', statusCode: 401);
    }
    final api = apiFor(session.serverUrl);
    try {
      return await request(api, session.token);
    } on SyncApiException catch (error) {
      if (error.code == 'unauthenticated') {
        await sessionEnded(SyncSessionEnd.revoked);
      } else if (error.code == 'account_deleted') {
        await sessionEnded(SyncSessionEnd.accountDeleted);
      }
      rethrow;
    } finally {
      api.close();
    }
  }

  /// Renames this device on the server and locally.
  Future<void> renameDevice(String name) async {
    await authenticated((api, token) => api.renameCurrentDevice(token, name));
    await _update(deviceName: name);
  }

  /// Records the household's new email address after the server changed it.
  Future<void> emailChanged(String email) => _update(email: email);

  Future<void> _update({String? deviceName, String? email}) async {
    final session = _session;
    if (session == null) return;
    final updated = SyncSession(
      serverUrl: session.serverUrl,
      token: session.token,
      deviceId: session.deviceId,
      deviceName: deviceName ?? session.deviceName,
      email: email ?? session.email,
    );
    await _store.save(updated);
    _session = updated;
    notifyListeners();
  }

  /// Unlinks this device after the server ended its session, keeping
  /// local data.
  Future<void> sessionEnded(SyncSessionEnd reason) async {
    if (_session == null) return;
    await _store.clear();
    await _onUnlinked?.call();
    _session = null;
    _justRegistered = false;
    sessionEnd = reason;
    notifyListeners();
  }

  void dismissSessionEnd() {
    sessionEnd = null;
    notifyListeners();
  }

  /// Signs this device out. Tries to end the session on the server, but
  /// unlinks locally even offline. Local cards and items are kept.
  Future<void> signOut() async {
    final session = _session;
    if (session == null) return;

    final api = apiFor(session.serverUrl);
    try {
      await api.signOut(session.token);
    } on SyncApiException {
      // Offline, already revoked or account deleted: unlink anyway.
    } finally {
      api.close();
    }
    await _store.clear();
    await _onUnlinked?.call();
    _session = null;
    _justRegistered = false;
    sessionEnd = null;
    notifyListeners();
  }
}
