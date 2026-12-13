import 'dart:async';
import 'dart:math';

import 'package:cardea/data/sync/first_sync.dart';
import 'package:cardea/data/sync/live_connection.dart';
import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/data/sync/sync_store.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:flutter/widgets.dart';

enum SyncStatus {
  /// Not linked to a household, or in the background.
  off,
  connecting,
  upToDate,

  /// Connection lost: changes are kept and sent after reconnecting.
  offline,

  /// First sync found data on both sides; the user has to choose.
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

  SyncStatus status = SyncStatus.off;

  /// Local changes the household refused, kept on this device.
  List<(SyncEntity, String, String?)> refused = const [];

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
    if (status == value) return;
    status = value;
    notifyListeners();
  }

  /// Connects, syncs fully and follows live changes until the connection
  /// ends, then reconnects with backoff while in the foreground.
  Future<void> _loop(int generation) async {
    var attempt = 0;
    try {
      while (generation == _generation) {
        final session = account.session;
        if (session == null) return;
        Duration? delay;
        _setStatus(SyncStatus.connecting);

        try {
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
            await _serial(_fullSync);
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
        SyncChangeEvent event;
        try {
          event = SyncChangeEvent.fromJson(message);
        } on FormatException {
          await _resync();
          return;
        }
        if (await store.installedRevision() == null) return;
        if (await store.applyChangeEvent(event)) {
          onDataChanged();
        } else {
          await _resync();
        }
      }).catchError((Object _) => _dropConnection()),
    );
  }

  /// Runs [task] after all earlier work.
  Future<void> _serial(Future<void> Function() task) {
    final next = _tail.then((_) => task());
    _tail = next.catchError((Object _) {});
    return next;
  }

  void _dropConnection() => unawaited(_live?.close());

  Future<void> _fullSync() async {
    if (await store.installedRevision() == null) {
      if (!await _firstSync()) return;
    } else {
      await _upload();
    }
    await _resync();
    await _refreshRefused();
    _setStatus(SyncStatus.upToDate);
  }

  /// Fetches household data before uploading anything. Returns `false`
  /// when both sides have data in a collection, which needs the user.
  Future<bool> _firstSync() async {
    final snapshot = await account.authenticated(
      (api, token) => api.getState(token),
    );
    final local = await store.localCollectionsWithData();
    final upload = <SyncEntity>{};
    final choice = <SyncEntity>{};
    for (final entity in SyncEntity.values) {
      if (!local.contains(entity)) continue;
      if (snapshot.of(entity).isEmpty) {
        upload.add(entity);
      } else {
        choice.add(entity);
      }
    }
    if (choice.isNotEmpty) {
      needsChoice = choice;
      _setStatus(SyncStatus.needsChoice);
      return false;
    }
    needsChoice = const {};
    await store.completeFirstSync(snapshot, {
      for (final entity in upload)
        entity: FirstSyncPlan.uploadAll(
          (await store.localEntities(entity)).keys,
        ),
    });
    onDataChanged();
    await _upload();
    return true;
  }

  /// The household's current data, for the first-sync choice.
  Future<SyncSnapshot> householdData() =>
      account.authenticated((api, token) => api.getState(token));

  /// Completes a first sync the user decided, then uploads and syncs.
  /// Collections without a plan take the household's data.
  Future<void> completeFirstSync(
    SyncSnapshot snapshot,
    Map<SyncEntity, FirstSyncPlan> plans,
  ) {
    return _serial(() async {
      await store.completeFirstSync(snapshot, plans);
      needsChoice = const {};
      onDataChanged();
      _setStatus(SyncStatus.connecting);
      try {
        await _upload();
        await _resync();
        await _refreshRefused();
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
      }
    }
  }

  Future<void> _refreshRefused() async {
    refused = await store.refusedWork();
    notifyListeners();
  }

  void _localChange() {
    if (status != SyncStatus.upToDate) return;
    _uploadTimer?.cancel();
    _uploadTimer = Timer(uploadDelay, _uploadNow);
  }

  void _uploadNow() {
    if (status != SyncStatus.upToDate) return;
    unawaited(
      _serial(() async {
        await _upload();
        await _refreshRefused();
      }).catchError((Object error) {
        // Rate limited or a connection problem: try again later.
        final seconds = error is SyncApiException ? error.retryAfter ?? 15 : 15;
        _uploadTimer?.cancel();
        _uploadTimer = Timer(Duration(seconds: seconds), _uploadNow);
      }),
    );
  }

  /// Sends refused work again as a new edit.
  Future<void> retryRefused(SyncEntity entity, String id) async {
    await store.retryRefused(entity, id);
    await _refreshRefused();
    _uploadNow();
  }

  /// Drops refused work and shows the household's version.
  Future<void> discardRefused(SyncEntity entity, String id) async {
    await store.discardRefused(entity, id);
    onDataChanged();
    await _refreshRefused();
  }
}
