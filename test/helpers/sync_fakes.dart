import 'package:sqflite/sqflite.dart';
import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/first_sync.dart';
import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/data/sync/sync_store.dart';
import 'package:cardea/data/sync/sync_session.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final serverUrl = Uri.parse('https://sync.example.com');
const grant = SessionGrant(
  token: 'tok',
  deviceId: 'c7087669-e385-494a-b1d3-68defcf054a4',
);

ServerInfo info({
  bool emailVerification = true,
  int protocolVersion = 1,
  bool passwordReset = true,
}) => ServerInfo(
  protocolVersion: protocolVersion,
  serverVersion: '0.2.0',
  registration: true,
  emailVerification: emailVerification,
  passwordReset: passwordReset,
  maxEntities: 5000,
  maxDevices: 20,
  maxEditsPerRequest: 500,
  maxRequestBytes: 1048576,
);

/// Records calls and answers from [fail] when set.
class FakeSyncApi implements SyncApi {
  final calls = <String>[];
  SyncApiException? fail;
  List<SyncDevice> devices = [
    SyncDevice(
      id: grant.deviceId,
      name: 'Phone',
      createdAt: 1765400000000,
      lastActiveAt: 1765480000000,
    ),
  ];

  Future<T> _answer<T>(String call, T value) async {
    calls.add(call);
    final error = fail;
    if (error != null) throw error;
    return value;
  }

  @override
  Uri get baseUrl => serverUrl;
  @override
  void close() {}
  @override
  Future<int> requestAccount(String email) =>
      _answer('requestAccount $email', 0);
  @override
  Future<SessionGrant> createAccount({
    required String email,
    required String password,
    required String deviceName,
  }) => _answer('createAccount $email $password $deviceName', grant);
  @override
  Future<SessionGrant> confirmAccount({
    required String email,
    required String code,
    required String password,
    required String deviceName,
  }) => _answer('confirmAccount $email $code $password $deviceName', grant);
  @override
  Future<SessionGrant> signIn({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    final call = 'signIn $email $password $deviceName';
    final failure = signInFailure;
    if (failure == null) return _answer(call, grant);
    calls.add(call);
    throw failure;
  }

  /// Fails only sign-in, after other calls succeed.
  SyncApiException? signInFailure;
  @override
  Future<void> signOut(String token) => _answer('signOut $token', null);
  @override
  Future<List<SyncDevice>> listDevices(String token) =>
      _answer('listDevices $token', List.of(devices));

  /// What `changeEmail` returns: `null` applies the change at once.
  int? emailCodeExpiresAt = 0;

  @override
  Future<void> changePassword(
    String token, {
    required String currentPassword,
    required String newPassword,
    required bool disconnectOthers,
  }) => _answer(
    'changePassword $token $currentPassword $newPassword $disconnectOthers',
    null,
  );

  @override
  Future<int?> changeEmail(
    String token, {
    required String email,
    required String password,
  }) => _answer('changeEmail $token $email $password', emailCodeExpiresAt);

  @override
  Future<void> confirmEmail(
    String token, {
    required String email,
    required String code,
  }) => _answer('confirmEmail $token $email $code', null);

  @override
  Future<void> deleteAccount(String token, {required String password}) =>
      _answer('deleteAccount $token $password', null);

  @override
  Future<void> requestPasswordReset(String email) =>
      _answer('requestPasswordReset $email', null);

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) => _answer('confirmPasswordReset $email $code $newPassword', null);

  @override
  Future<void> renameCurrentDevice(String token, String name) =>
      _answer('renameCurrentDevice $token $name', null);
  @override
  Future<void> disconnectDevice(
    String token, {
    required String deviceId,
    required String password,
  }) => _answer('disconnectDevice $token $deviceId $password', null);
  @override
  Future<void> disconnectOtherDevices(
    String token, {
    required String password,
  }) => _answer('disconnectOtherDevices $token $password', null);
  @override
  Future<DeviceLink> createDeviceLink(
    String token, {
    required String password,
  }) => _answer(
    'createDeviceLink $token $password',
    const DeviceLink(code: 'M4X7KQ2P', expiresAt: 1765480000000),
  );
  @override
  Future<SessionGrant> claimDeviceLink({
    required String code,
    required String deviceName,
  }) => _answer('claimDeviceLink $code $deviceName', grant);
  @override
  Future<ServerInfo> getInfo() => _answer('getInfo', serverInfo);
  ServerInfo serverInfo = info();

  /// Answers `GET /v1/state` and `POST /v1/edits` when set.
  Future<SyncSnapshot> Function()? onGetState;
  Future<EditResults> Function(List<QueuedEdit> edits)? onPostEdits;

  @override
  Future<SyncSnapshot> getState(String token) async {
    calls.add('getState $token');
    final error = fail;
    if (error != null) throw error;
    return onGetState!();
  }

  @override
  Future<EditResults> postEdits(String token, List<QueuedEdit> edits) async {
    calls.add('postEdits $token ${edits.length}');
    final error = fail;
    if (error != null) throw error;
    return onPostEdits!(edits);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void resetStorage({Map<String, Object> prefs = const {}}) {
  SharedPreferences.setMockInitialValues(prefs);
  FlutterSecureStorage.setMockInitialValues({});
}

Future<SyncAccountViewModel> loadedAccount(FakeSyncApi api) async {
  final account = SyncAccountViewModel(
    store: SyncSessionStore(),
    api: (_) => api,
  );
  await account.load();
  return account;
}

/// A sync engine that only reports a status, for screen tests.
class FakeSyncEngine extends ChangeNotifier implements SyncEngine {
  @override
  SyncStatus status = SyncStatus.upToDate;
  @override
  List<RefusedChange> refused = const [];
  final resolutions = <(RefusedChange, bool)>[];
  bool resolutionSucceeds = true;

  @override
  Future<bool> resolveRefused(
    RefusedChange change, {
    required bool retry,
  }) async {
    resolutions.add((change, retry));
    return resolutionSucceeds;
  }

  @override
  Set<SyncEntity> needsChoice = const {};

  /// For the first-sync screen.
  Set<SyncEntity> imports = const {};
  SyncSnapshot? household;
  Map<SyncEntity, Map<String, EntityFields>> local = const {};
  Map<SyncEntity, FirstSyncPlan>? completedPlans;

  @override
  SyncStore get store => _FakeStore(this);

  @override
  Future<SyncSnapshot> householdData() async => household!;

  @override
  Future<void> completeFirstSync(
    SyncSnapshot snapshot,
    Map<SyncEntity, FirstSyncPlan> plans, {
    required FirstSyncLocal expectedLocal,
  }) async {
    completedPlans = plans;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStore implements SyncStore {
  _FakeStore(this.engine);

  final FakeSyncEngine engine;

  @override
  Future<Set<SyncEntity>> pendingImports([DatabaseExecutor? executor]) async =>
      engine.imports;

  @override
  Future<FirstSyncLocal> reviewData() async => {
    for (final entity
        in engine.imports.isEmpty ? SyncEntity.values : engine.imports)
      entity: engine.local[entity] ?? const {},
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> pumpApp(
  WidgetTester tester,
  SyncAccountViewModel account,
  Widget home,
) async {
  // Tall enough that the whole account page is built.
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: account),
        ChangeNotifierProvider<SyncEngine>(create: (_) => FakeSyncEngine()),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Opens [page] above the Sync screen, as the server screen does.
Future<void> openFromSyncPage(WidgetTester tester, Widget page) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  navigator.push(MaterialPageRoute<void>(builder: (_) => page));
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.widgetWithText(TextFormField, label), text);
}
