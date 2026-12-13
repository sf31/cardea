import 'package:cardea/data/sync/invitation.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/sync_session.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/shared/feedback.dart';
import 'package:cardea/ui/sync/first_sync_page.dart';
import 'package:cardea/ui/sync/sync_account_settings.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_engine.dart';
import 'package:cardea/ui/sync/sync_forms.dart';
import 'package:cardea/ui/sync/sync_invitation_page.dart';
import 'package:cardea/ui/sync/sync_server_page.dart';
import 'package:cardea/ui/sync/sync_status.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// The Sync entry in Settings: server choice when not linked, otherwise
/// this device's account.
class SyncPage extends StatelessWidget {
  const SyncPage({super.key});

  static const routeName = '/sync';

  static Route<void> route() => MaterialPageRoute<void>(
    settings: const RouteSettings(name: routeName),
    builder: (_) => const SyncPage(),
  );

  @override
  Widget build(BuildContext context) {
    final account = context.watch<SyncAccountViewModel>();
    if (account.isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)?.syncTitle ?? ''),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return account.session == null
        ? SyncServerPage(
          fetchInfo: account.fetchInfo,
          sessionEnd: account.sessionEnd,
          onDismissSessionEnd: account.dismissSessionEnd,
        )
        : const SyncAccountPage();
  }
}

/// Shows the linked account and its devices.
class SyncAccountPage extends StatefulWidget {
  const SyncAccountPage({super.key});

  @override
  State<SyncAccountPage> createState() => _SyncAccountPageState();
}

class _SyncAccountPageState extends State<SyncAccountPage> {
  List<SyncDevice>? _devices;
  String? _devicesError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    final account = context.read<SyncAccountViewModel>();
    setState(() => _devicesError = null);
    try {
      final devices = await account.authenticated(
        (api, token) => api.listDevices(token),
      );
      if (mounted) setState(() => _devices = devices);
    } on SyncApiException catch (error) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        setState(() => _devicesError = syncErrorMessage(l10n, error));
      }
    }
  }

  /// Runs [action], reporting failures; returns whether it succeeded.
  Future<bool> _run(
    Future<void> Function() action, {
    bool confirmsPassword = false,
  }) async {
    if (_busy) return false;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await action();
      return true;
    } on SyncApiException catch (error) {
      if (mounted) {
        showSyncError(
          context,
          confirmsPassword
              ? syncPasswordErrorMessage(l10n, error)
              : syncErrorMessage(l10n, error),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename(SyncSession session) async {
    final account = context.read<SyncAccountViewModel>();
    final name = await askDeviceName(context, session.deviceName);
    if (name == null || name == session.deviceName || !mounted) return;
    if (await _run(() => account.renameDevice(name))) await _loadDevices();
  }

  Future<void> _disconnect(SyncDevice device) async {
    final l10n = AppLocalizations.of(context)!;
    final account = context.read<SyncAccountViewModel>();
    final password = await askPassword(
      context,
      title: l10n.syncDisconnectDeviceTitle(device.name),
      body: l10n.syncDisconnectDeviceBody,
      confirmLabel: l10n.syncDisconnectBtn,
    );
    if (password == null || !mounted) return;
    final done = await _run(
      () => account.authenticated(
        (api, token) => api.disconnectDevice(
          token,
          deviceId: device.id,
          password: password,
        ),
      ),
      confirmsPassword: true,
    );
    if (done) await _loadDevices();
  }

  Future<void> _disconnectOthers() async {
    final l10n = AppLocalizations.of(context)!;
    final account = context.read<SyncAccountViewModel>();
    final password = await askPassword(
      context,
      title: l10n.syncDisconnectOthersTitle,
      body: l10n.syncDisconnectOthersBody,
      confirmLabel: l10n.syncDisconnectBtn,
    );
    if (password == null || !mounted) return;
    final done = await _run(
      () => account.authenticated(
        (api, token) => api.disconnectOtherDevices(token, password: password),
      ),
      confirmsPassword: true,
    );
    if (done) await _loadDevices();
  }

  Future<void> _changePassword() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SyncChangePasswordPage()),
    );
    if (changed != true || !mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.syncPasswordChanged)));
    await _loadDevices();
  }

  Future<void> _changeEmail() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SyncChangeEmailPage()),
    );
    if (changed == true) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.syncEmailChanged)));
    }
  }

  Future<void> _invite(SyncSession session) async {
    final l10n = AppLocalizations.of(context)!;
    final account = context.read<SyncAccountViewModel>();
    final navigator = Navigator.of(context);
    final password = await askPassword(
      context,
      title: l10n.syncAddDeviceTitle,
      body: l10n.syncAddDeviceBody,
      confirmLabel: l10n.syncCreateInvitationBtn,
    );
    if (password == null || !mounted) return;
    DeviceLink? link;
    await _run(() async {
      link = await account.authenticated(
        (api, token) => api.createDeviceLink(token, password: password),
      );
    }, confirmsPassword: true);
    final created = link;
    if (created == null) return;
    await navigator.push(
      MaterialPageRoute<void>(
        builder:
            (_) => SyncInvitationPage(
              invitation: Invitation(
                serverUrl: session.serverUrl,
                code: created.code,
              ),
              expiresAt: DateTime.fromMillisecondsSinceEpoch(created.expiresAt),
            ),
      ),
    );
    if (mounted) await _loadDevices();
  }

  Future<void> _signOut() async {
    final l10n = AppLocalizations.of(context)!;
    final account = context.read<SyncAccountViewModel>();
    final confirmed = await confirmAction(
      context,
      title: l10n.syncSignOutTitle,
      body: l10n.syncSignOutBody,
      confirmLabel: l10n.syncSignOutBtn,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    await account.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final session = context.watch<SyncAccountViewModel>().session;
    if (session == null) return const SizedBox.shrink();
    final devices = _devices;
    final dateFormat = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncTitle)),
      body: RefreshIndicator(
        onRefresh: _loadDevices,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            Builder(
              builder: (context) {
                final status = context.watch<SyncEngine>().status;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      leading: Icon(syncStatusIcon(status)),
                      title: Text(syncStatusText(l10n, status)),
                    ),
                    if (status == SyncStatus.needsChoice)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: FilledButton(
                          onPressed:
                              () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const FirstSyncPage(),
                                ),
                              ),
                          child: Text(l10n.firstSyncTitle),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SyncRefusedList(),
            // Only self-hosters see where their data lives.
            if (session.serverUrl != cardeaServer)
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: Text(l10n.syncServerLabel),
                subtitle: Text(session.serverUrl.toString()),
                trailing: const Icon(Icons.chevron_right),
                onTap:
                    () => showServerDetails(
                      context,
                      session.serverUrl,
                      context.read<SyncAccountViewModel>().fetchInfo,
                    ),
              ),
            if (session.email != null)
              ListTile(
                leading: const Icon(Icons.alternate_email),
                title: Text(l10n.syncEmailLabel),
                subtitle: Text(session.email!),
              ),
            const Divider(),
            ListTile(
              title: Text(
                l10n.syncDevicesTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (devices == null && _devicesError == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_devicesError != null)
              ListTile(
                title: Text(
                  _devicesError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                trailing: TextButton(
                  onPressed: _loadDevices,
                  child: Text(l10n.retryBtnLabel),
                ),
              ),
            for (final device in devices ?? const <SyncDevice>[])
              device.id == session.deviceId.toLowerCase()
                  ? ListTile(
                    leading: const Icon(Icons.smartphone),
                    title: Text(session.deviceName),
                    subtitle: Text(l10n.syncThisDevice),
                    trailing: IconButton(
                      tooltip: l10n.syncRenameDeviceTitle,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: _busy ? null : () => _rename(session),
                    ),
                  )
                  : ListTile(
                    leading: const Icon(Icons.devices_other),
                    title: Text(device.name),
                    subtitle: Text(
                      l10n.syncDeviceLastActive(
                        dateFormat.format(
                          DateTime.fromMillisecondsSinceEpoch(
                            device.lastActiveAt,
                          ),
                        ),
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: l10n.syncDisconnectBtn,
                      icon: const Icon(Icons.link_off),
                      onPressed: _busy ? null : () => _disconnect(device),
                    ),
                  ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: FilledButton.icon(
                onPressed: _busy ? null : () => _invite(session),
                icon: const Icon(Icons.qr_code),
                label: Text(l10n.syncAddDeviceTitle),
              ),
            ),
            if ((devices?.length ?? 0) > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: OutlinedButton(
                  onPressed: _busy ? null : _disconnectOthers,
                  child: Text(l10n.syncDisconnectOthersTitle),
                ),
              ),
            const Divider(height: 32),
            ListTile(
              title: Text(
                l10n.syncAccountTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.password),
              title: Text(l10n.syncChangePasswordTitle),
              enabled: !_busy,
              onTap: _changePassword,
            ),
            ListTile(
              leading: const Icon(Icons.alternate_email),
              title: Text(l10n.syncChangeEmailTitle),
              enabled: !_busy,
              onTap: _changeEmail,
            ),
            ListTile(
              leading: Icon(
                Icons.delete_forever_outlined,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                l10n.syncDeleteAccountTitle,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              enabled: !_busy,
              onTap: () => deleteHouseholdAccount(context),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _signOut,
                icon: const Icon(Icons.logout),
                label: Text(l10n.syncSignOutBtn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
