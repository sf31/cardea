import 'dart:async';
import 'dart:math';

import 'package:cardea/data/models/backup_data.model.dart';
import 'package:cardea/data/sync/first_sync.dart';
import 'package:cardea/data/sync/live_connection.dart';
import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/data/sync/sync_store.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/widgets.dart';

enum SyncStatus {
  /// Not linked to a household, or in the background.
  off,
  connecting,
  upToDate,
  syncing,
  refused,

  /// Connection lost: changes are kept and sent after reconnecting.
  offline,

  /// First sync or a local import needs the user's choice.
  needsChoice,

  /// The server speaks another protocol version.
  incompatible,
}

/// Keeps local data and the household in step while the app is in the
/// foreground, following the client rules of the contract (section 10).
///
/// One cycle runs at a time: work is chained in order, so uploads, snapshots
/// and live events never interleave. Local use never waits for it.
class SyncEngine with ChangeNotifier {
  SyncEngine({
    required this.account,
    required this.store,
    required this.onDataChanged,
    LiveConnector connect = connectLive,
    this.uploadDelay = const Duration(milliseconds: 500),
    Future<void> Function(Duration)? wait,
    bool followLifecycle = true,
  }) : _connect = connect,
       _wait = wait ?? Future<void>.delayed {
    account.addListener(_accountChanged);
    store.queued.addListener(_localChange);
    if (followLifecycle) {
      _lifecycle = AppLifecycleListener(onStateChange: _lifecycleChanged);
    }
    _accountChanged();
  }

  final SyncAccountViewModel account;
  final SyncStore store;

  /// Called after server data changed what the lists show.
  final VoidCallback onDataChanged;

  final LiveConnector _connect;
  final Future<void> Function(Duration) _wait;
  final Duration uploadDelay;
  AppLifecycleListener? _lifecycle;

  SyncStatus _connection = SyncStatus.off;
  bool _outstanding = false;

  SyncStatus get status {
    if (_connection != SyncStatus.upToDate) return _connection;
    if (refused.isNotEmpty) return SyncStatus.refused;
    return _outstanding ? SyncStatus.syncing : SyncStatus.upToDate;
  }

  /// Local changes the household refused, kept on this device.
  List<RefusedChange> refused = const [];

  /// Collections where first sync needs the user's choice.
  Set<SyncEntity> needsChoice = const {};

  bool _foreground = true;
  int _generation = 0;
  bool _running = false;
  LiveConnection? _live;
  ServerInfo? _info;
  Future<void> _tail = Future.value();
  Timer? _uploadTimer;
  final _random = Random();

  @override
  void dispose() {
    _stop();
    _lifecycle?.dispose();
    account.removeListener(_accountChanged);
    store.queued.removeListener(_localChange);
    super.dispose();
  }

  void _accountChanged() {
    if (account.session == null) {
      _stop();
      refused = const [];
      _outstanding = false;
      needsChoice = const {};
      _setStatus(SyncStatus.off);
    } else {
      _start();
    }
  }

  void _lifecycleChanged(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _foreground = true;
        _start();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _foreground = false;
        _stop();
        _setStatus(SyncStatus.off);
      case AppLifecycleState.inactive:
        break;
    }
  }

  void _start() {
    if (_running || !_foreground || account.session == null) return;
    _running = true;
    unawaited(_loop(++_generation));
  }

  void _stop() {
    _generation++;
    _running = false;
    _uploadTimer?.cancel();
    final live = _live;
    _live = null;
    unawaited(live?.close());
  }

  void _setStatus(SyncStatus value) {
    if (_connection == value) return;
    _connection = value;
    notifyListeners();
    // An edit may have arrived after the upload, during snapshot download.
    if (_canUpload && _outstanding) _uploadNow();
  }

  /// Connects, syncs fully and follows live changes until the connection
  /// ends, then reconnects with backoff while in the foreground.
  Future<void> _loop(int generation) async {
    var attempt = 0;
    try {
      while (generation == _generation) {
        final session = account.session;
        if (session == null) return;
        final justRegistered = account.takeRegistration();
        Duration? delay;
        _setStatus(SyncStatus.connecting);

        try {
          if (attempt == 0) {
            // Refusals must be accessible even on an offline cold start.
            await _refreshWork();
            if (generation != _generation) return;
          }
          final api = account.apiFor(session.serverUrl);
          try {
            _info = await api.getInfo();
          } finally {
            api.close();
          }
          if (!_info!.isCompatible) {
            _setStatus(SyncStatus.incompatible);
            return;
          }
          if (generation != _generation) return;

          final live = await _connect(session.serverUrl, session.token);
          if (generation != _generation) {
            await live.close();
            return;
          }
          _live = live;
          final ready = Completer<void>();
          final closed = Completer<void>();
          live.messages.listen(
            (message) => _onMessage(message, ready),
            onError: (_) {},
            onDone: closed.complete,
            cancelOnError: false,
          );
          await Future.any([
            ready.future,
            closed.future,
          ]).timeout(const Duration(seconds: 15));

          if (ready.isCompleted) {
            // Live events wait in the chain behind the full sync.
            await _serial(() async {
              if (generation != _generation || closed.isCompleted) return;
              await _fullSync(justRegistered: justRegistered);
            });
            attempt = 0;
            await closed.future;
          }
          if (generation != _generation) return;

          switch (live.closeCode) {
            case LiveCloseCode.unauthenticated:
              await account.sessionEnded(SyncSessionEnd.revoked);
              return;
            case LiveCloseCode.accountDeleted:
              await account.sessionEnded(SyncSessionEnd.accountDeleted);
              return;
            case LiveCloseCode.tooManyConnections:
              delay = const Duration(minutes: 1);
          }
        } on SyncApiException catch (error) {
          // Session errors already unlinked the device.
          if (account.session == null) return;
          if (error.retryAfter != null) {
            delay = Duration(seconds: error.retryAfter!);
          }
        } catch (_) {
          // Network failures and timeouts: reconnect below.
        }

        if (generation != _generation) return;
        final live = _live;
        _live = null;
        unawaited(live?.close());
        if (generation != _generation) return;
        _setStatus(SyncStatus.offline);
        attempt++;
        await _wait(delay ?? _backoff(attempt));
      }
    } finally {
      if (generation == _generation) _running = false;
    }
  }

  Duration _backoff(int attempt) {
    final seconds = min(60, 1 << min(attempt, 6));
    return Duration(milliseconds: seconds * 1000 + _random.nextInt(1000));
  }

  void _onMessage(Object? message, Completer<void> ready) {
    if (message is! Map<String, dynamic>) return;
    if (!ready.isCompleted) {
      if (message['type'] == 'ready') ready.complete();
      return;
    }
    if (message['type'] != 'changed') return;
    unawaited(
      _serial(() async {
        if (await store.installedRevision() == null) return;
        SyncChangeEvent event;
        try {
          event = SyncChangeEvent.fromJson(message);
        } on FormatException {
          await _resync();
          await _refreshWork();
          return;
        }
        if (await store.applyChangeEvent(event)) {
          onDataChanged();
        } else {
          await _resync();
        }
        if (refused.isNotEmpty || _outstanding) await _refreshWork();
      }).catchError((Object _) => _dropConnection()),
    );
  }

  /// Runs [task] after all earlier work.
  Future<T> _serial<T>(Future<T> Function() task) {
    final next = _tail.then((_) => task());
    _tail = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// Wait for any in-flight upload before previewing unsent work. Keep live
  /// events and automatic uploads behind the decision, without locking SQLite.
  Future<bool> importBackup(
    Future<BackupData?> Function(bool linked, Set<SyncEntity> unsent) confirm,
  ) {
    return _serial(() async {
      if (account.isLoading) throw StateError('Session still loading.');
      final session = account.session;
      final linked = session != null;
      final unsent = linked ? await store.unsentCollections() : <SyncEntity>{};
      final backup = await confirm(linked, unsent);
      if (backup == null) return false;
      if (account.session != session) throw StateError('Session changed.');
      await store.restoreBackup(backup, linked: linked);
      onDataChanged();
      if (linked && account.session == session) {
        needsChoice = await store.pendingImports();
        await _refreshWork();
        if (_canUpload) {
          _setStatus(SyncStatus.needsChoice);
        }
      }
      return true;
    });
  }

  void _dropConnection() => unawaited(_live?.close());

  Future<void> _fullSync({required bool justRegistered}) async {
    final imports = await store.pendingImports();
    if (await store.installedRevision() == null) {
      if (imports.isNotEmpty) {
        needsChoice = imports;
        _setStatus(SyncStatus.needsChoice);
        return;
      }
      if (!await _firstSync(justRegistered: justRegistered)) return;
    } else {
      await _upload();
    }
    await _resync();
    await _refreshWork();
    needsChoice = imports;
    _setStatus(imports.isEmpty ? SyncStatus.upToDate : SyncStatus.needsChoice);
  }

  /// An empty collection may have been deliberately cleared. Only this
  /// device's fresh registration can seed an untouched household.
  Future<bool> _firstSync({required bool justRegistered}) async {
    final generation = _generation;
    final snapshot = await householdData();
    final local = await store.reviewData();
    final populated = {
      for (final entry in local.entries)
        if (entry.value.isNotEmpty) entry.key,
    };
    if (generation != _generation) return false;
    if (populated.isNotEmpty) {
      final canSeed =
          justRegistered &&
          snapshot.revision == 0 &&
          snapshot.cards.isEmpty &&
          snapshot.items.isEmpty;
      if (!canSeed || !await _unchanged(snapshot)) {
        if (generation != _generation) return false;
        needsChoice = populated;
        _setStatus(SyncStatus.needsChoice);
        return false;
      }
    }
    if (generation != _generation) return false;
    needsChoice = const {};
    await store.completeFirstSync(snapshot, {
      for (final entity in populated)
        entity: FirstSyncPlan.uploadAll(local[entity]!.keys),
    }, expectedLocal: local);
    onDataChanged();
    await _upload();
    return true;
  }

  Future<bool> _unchanged(SyncSnapshot snapshot) async {
    final latest = await householdData();
    if (latest.revision != snapshot.revision) return false;
    // A server restore can reuse a revision. Compare the data already
    // returned by the snapshot request before trusting the review.
    for (final entity in SyncEntity.values) {
      final before = snapshot.of(entity);
      final after = latest.of(entity);
      if (before.length != after.length ||
          before.entries.any((e) => !mapEquals(e.value, after[e.key]))) {
        return false;
      }
    }
    return true;
  }

  /// The household's current data, for the first-sync choice.
  Future<SyncSnapshot> householdData() =>
      account.authenticated((api, token) => api.getState(token));

  /// Completes a first sync the user decided, then uploads and syncs.
  /// Only empty, non-imported collections can omit a plan.
  Future<void> completeFirstSync(
    SyncSnapshot snapshot,
    Map<SyncEntity, FirstSyncPlan> plans, {
    required FirstSyncLocal expectedLocal,
  }) {
    final session = account.session;
    return _serial(() async {
      if (session == null ||
          account.session != session ||
          !await _unchanged(snapshot) ||
          account.session != session) {
        throw const FirstSyncReviewChanged();
      }
      await store.completeFirstSync(
        snapshot,
        plans,
        expectedLocal: expectedLocal,
      );
      needsChoice = const {};
      onDataChanged();
      _setStatus(SyncStatus.connecting);
      try {
        await _upload();
        await _resync();
        await _refreshWork();
        _setStatus(SyncStatus.upToDate);
      } catch (_) {
        // Saved and queued: the next connection finishes the upload.
        _dropConnection();
      }
    });
  }

  Future<void> _resync() async {
    final snapshot = await account.authenticated(
      (api, token) => api.getState(token),
    );
    await store.installSnapshot(snapshot);
    onDataChanged();
  }

  /// Uploads every pending edit in batches within the server's limits.
  Future<void> _upload() async {
    final info = _info;
    if (info == null) return;
    var maxEdits = info.maxEditsPerRequest;

    while (true) {
      final pending = await store.pendingEdits();
      if (pending.isEmpty) return;
      final split = batchEdits(
        pending,
        maxEdits: maxEdits,
        maxBytes: info.maxRequestBytes,
      );
      if (split.tooLarge.isNotEmpty) {
        await store.refuse(
          split.tooLarge.map((edit) => edit.editId),
          'payload_too_large',
        );
        continue;
      }

      for (final batch in split.batches) {
        final EditResults results;
        try {
          results = await account.authenticated(
            (api, token) => api.postEdits(token, batch),
          );
        } on SyncApiException catch (error) {
          if (error.code == 'payload_too_large' && batch.length > 1) {
            // The limits shrank: retry in smaller batches.
            maxEdits = max(1, batch.length ~/ 2);
            break;
          }
          if (error.code == 'payload_too_large' ||
              error.code == 'invalid_request') {
            // Never accepted as sent: keep it aside instead of retrying.
            await store.refuse(batch.map((edit) => edit.editId), error.code);
            break;
          }
          rethrow;
        }
        await store.applyResults(results);
        onDataChanged();
        if (results.results.any((r) => r.status == EditStatus.rejected)) {
          // Dependent edits may have moved out of the automatic queue.
          await _refreshWork();
          break;
        }
      }
    }
  }

  Future<void> _refreshWork() async {
    final generation = _generation;
    final changes = await store.refusedWork();
    final outstanding = changes.isNotEmpty || await store.hasOutstandingEdits();
    if (generation != _generation || account.session == null) return;
    refused = changes;
    _outstanding = outstanding;
    notifyListeners();
  }

  void _localChange() {
    _outstanding = true;
    notifyListeners();
    if (!_canUpload) {
      if (refused.isNotEmpty) unawaited(_serial(_refreshWork));
      return;
    }
    _uploadTimer?.cancel();
    _uploadTimer = Timer(uploadDelay, _uploadNow);
  }

  // Collections outside a pending import continue to sync normally.
  bool get _canUpload =>
      _connection == SyncStatus.upToDate ||
      _connection == SyncStatus.needsChoice;

  void _uploadNow() {
    if (!_canUpload) return;
    unawaited(
      _serial(() async {
        try {
          await _upload();
        } finally {
          await _refreshWork();
        }
      }).catchError((Object error) {
        // Rate limited or a connection problem: try again later.
        final seconds = error is SyncApiException ? error.retryAfter ?? 15 : 15;
        _uploadTimer?.cancel();
        _uploadTimer = Timer(Duration(seconds: seconds), _uploadNow);
      }),
    );
  }

  /// Serialize user decisions with incoming changes and in-flight uploads.
  /// A retry while offline stays in the queue until the next connection.
  Future<bool> resolveRefused(RefusedChange change, {required bool retry}) {
    return _serial(() async {
      final resolved = await store.resolveRefused(change, retry: retry);
      if (resolved) onDataChanged();
      await _refreshWork();
      if (retry && resolved) _uploadNow();
      return resolved;
    });
  }
}
