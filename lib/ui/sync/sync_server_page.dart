import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_forms.dart';
import 'package:cardea/ui/sync/sync_join_page.dart';
import 'package:cardea/ui/sync/sync_register_page.dart';
import 'package:cardea/ui/sync/sync_sign_in_page.dart';
import 'package:flutter/material.dart';

/// Fetches `GET /v1/info` from a server base URL.
typedef FetchServerInfo = Future<ServerInfo> Function(Uri baseUrl);

/// Introduces sync when this device is not linked: one button starts with
/// Cardea, and a quiet link leads to a self-hosted server.
class SyncServerPage extends StatelessWidget {
  const SyncServerPage({
    super.key,
    required this.fetchInfo,
    this.sessionEnd,
    this.onDismissSessionEnd,
  });

  final FetchServerInfo fetchInfo;

  /// Why the server ended the previous session, if it did.
  final SyncSessionEnd? sessionEnd;
  final VoidCallback? onDismissSessionEnd;

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ended = sessionEnd;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncTitle)),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (ended != null)
                      _SessionEndNotice(
                        sessionEnd: ended,
                        onDismiss: onDismissSessionEnd,
                      ),
                    const Spacer(),
                    Center(
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        foregroundColor: theme.colorScheme.onPrimaryContainer,
                        child: const Icon(Icons.cloud_sync_outlined, size: 40),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      l10n.syncHeadline,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.syncSubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: TextButton(
                        onPressed: () => showSyncLearnMore(context),
                        child: Text(l10n.syncLearnMore),
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: 24),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed:
                          () => _open(
                            context,
                            SyncStartPage(
                              serverUrl: cardeaServer,
                              fetchInfo: fetchInfo,
                            ),
                          ),
                      child: Text(l10n.syncStartBtn),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed:
                          () => _open(
                            context,
                            SyncOwnServerPage(fetchInfo: fetchInfo),
                          ),
                      child: Text(l10n.syncOwnServerBtn),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionEndNotice extends StatelessWidget {
  const _SessionEndNotice({required this.sessionEnd, this.onDismiss});

  final SyncSessionEnd sessionEnd;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.errorContainer,
      child: ListTile(
        title: Text(
          sessionEnd == SyncSessionEnd.accountDeleted
              ? l10n.syncAccountDeletedNotice
              : l10n.syncSessionRevokedNotice,
          style: TextStyle(color: colors.onErrorContainer),
        ),
        trailing: IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const Icon(Icons.close),
          color: colors.onErrorContainer,
          onPressed: onDismiss,
        ),
      ),
    );
  }
}

/// Explains what sync shares, what stays local and who can read it.
Future<void> showSyncLearnMore(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder:
        (context) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.syncLearnMoreTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                for (final (icon, text) in [
                  (Icons.group_outlined, l10n.syncIntroBody),
                  (Icons.smartphone, l10n.syncIntroLocal),
                  (Icons.lock_outline, l10n.syncIntroOperator),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(icon),
                    title: Text(text),
                  ),
              ],
            ),
          ),
        ),
  );
}

/// Lets the user create a household, join one or sign in on [serverUrl].
class SyncStartPage extends StatefulWidget {
  const SyncStartPage({
    super.key,
    required this.serverUrl,
    required this.fetchInfo,
    this.info,
  });

  final Uri serverUrl;
  final FetchServerInfo fetchInfo;

  /// A result the caller already has, so the page needs no new check.
  final ServerInfo? info;

  @override
  State<SyncStartPage> createState() => _SyncStartPageState();
}

class _SyncStartPageState extends State<SyncStartPage> {
  late Future<ServerInfo> _check = switch (widget.info) {
    final info? => Future.value(info),
    null => widget.fetchInfo(widget.serverUrl),
  };

  void _retry() {
    // FutureBuilder listens from the next frame; until then, a failure
    // must not count as unhandled.
    final check = widget.fetchInfo(widget.serverUrl)..ignore();
    setState(() {
      _check = check;
    });
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  /// Why account actions are unavailable, or null when they are (or the
  /// check is still running). Cardea users get a plain message; self-hosters
  /// get the detail.
  String? _problem(
    AppLocalizations l10n,
    AsyncSnapshot<ServerInfo> snapshot,
    bool custom,
  ) {
    if (snapshot.connectionState != ConnectionState.done) return null;
    final info = snapshot.data;
    final error = snapshot.error;
    if (info != null) {
      if (info.isCompatible) return null;
      return custom ? l10n.syncServerIncompatible : l10n.syncUpdateAppNeeded;
    }
    if (!custom) return l10n.syncNotAvailableNow;
    return error is SyncApiException
        ? syncErrorMessage(l10n, error)
        : l10n.syncServerUnavailable;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final custom = widget.serverUrl != cardeaServer;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncStartBtn)),
      body: FutureBuilder<ServerInfo>(
        future: _check,
        builder: (context, snapshot) {
          // Never enable account actions with a previous check's result.
          final ready = snapshot.connectionState == ConnectionState.done;
          final data = ready ? snapshot.data : null;
          final usable = data != null && data.isCompatible ? data : null;
          final problem = _problem(l10n, snapshot, custom);
          final waiting =
              ready
                  ? null
                  : const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.syncStartQuestion, style: theme.textTheme.titleLarge),
              if (custom) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.syncUsingServer(widget.serverUrl.toString()),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (problem != null) ...[
                const SizedBox(height: 12),
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: ListTile(
                    title: Text(
                      problem,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                    trailing:
                        data == null
                            ? TextButton(
                              onPressed: _retry,
                              child: Text(l10n.retryBtnLabel),
                            )
                            : null,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _Choice(
                icon: Icons.add_home_outlined,
                title: l10n.syncCreateHouseholdTitle,
                body:
                    usable != null && !usable.registration
                        ? l10n.syncCreateHouseholdClosed
                        : l10n.syncCreateHouseholdBody,
                trailing: waiting,
                onTap:
                    usable != null && usable.registration
                        ? () => _open(
                          SyncRegisterPage(
                            serverUrl: widget.serverUrl,
                            info: usable,
                          ),
                        )
                        : null,
              ),
              _Choice(
                icon: Icons.qr_code_scanner,
                title: l10n.syncJoinTitle,
                body: l10n.syncJoinOptionBody,
                onTap: () => _open(const SyncJoinPage()),
              ),
              _Choice(
                icon: Icons.login,
                title: l10n.syncSignInBtn,
                body: l10n.syncSignInOptionBody,
                trailing: waiting,
                onTap:
                    usable != null
                        ? () => _open(
                          SyncSignInPage(
                            serverUrl: widget.serverUrl,
                            info: usable,
                          ),
                        )
                        : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        enabled: onTap != null,
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(title),
        subtitle: Text(body),
        trailing: trailing ?? const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// Connects to a self-hosted server and shows what it reports.
class SyncOwnServerPage extends StatefulWidget {
  const SyncOwnServerPage({super.key, required this.fetchInfo});

  final FetchServerInfo fetchInfo;

  @override
  State<SyncOwnServerPage> createState() => _SyncOwnServerPageState();
}

class _SyncOwnServerPageState extends State<SyncOwnServerPage> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  Uri? _baseUrl;
  Future<ServerInfo>? _check;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _connect() {
    if (!_form.currentState!.validate()) return;
    final url = parseServerUrl(_address.text);
    final check = widget.fetchInfo(url)..ignore();
    FocusScope.of(context).unfocus();
    setState(() {
      _baseUrl = url;
      _check = check;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final baseUrl = _baseUrl;
    final check = _check;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncOwnServerTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.syncOwnServerBody),
          const SizedBox(height: 24),
          Form(
            key: _form,
            child: TextFormField(
              controller: _address,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.go,
              onFieldSubmitted: (_) => _connect(),
              validator: (value) {
                try {
                  parseServerUrl(value ?? '');
                  return null;
                } on FormatException {
                  return l10n.syncServerAddressInvalid;
                }
              },
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: l10n.syncServerAddressLabel,
                hintText: l10n.syncServerAddressHint,
                errorMaxLines: 3,
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _connect, child: Text(l10n.syncConnectBtn)),
          if (check != null && baseUrl != null)
            FutureBuilder<ServerInfo>(
              future: check,
              builder: (context, snapshot) {
                // Never show a previous address's result for this one.
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: LinearProgressIndicator(),
                  );
                }
                final info = snapshot.data;
                final error = snapshot.error;
                if (info == null) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Text(
                      error is SyncApiException
                          ? syncErrorMessage(l10n, error)
                          : l10n.syncServerUnavailable,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed:
                          info.isCompatible
                              ? () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder:
                                      (_) => SyncStartPage(
                                        serverUrl: baseUrl,
                                        fetchInfo: widget.fetchInfo,
                                        info: info,
                                      ),
                                ),
                              )
                              : null,
                      child: Text(l10n.syncContinueWithServer),
                    ),
                    const SizedBox(height: 16),
                    ServerDetails(serverUrl: baseUrl, info: info),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

/// What a server reports about itself: address, versions, features, limits.
class ServerDetails extends StatelessWidget {
  const ServerDetails({super.key, required this.serverUrl, required this.info});

  final Uri serverUrl;
  final ServerInfo info;

  static String _bytes(int bytes) =>
      bytes >= 1024 * 1024
          ? '${_trim(bytes / (1024 * 1024))} MB'
          : '${_trim(bytes / 1024)} KB';

  static String _trim(double value) =>
      value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final compatible = info.isCompatible;

    Widget row(String label, String value) => ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      title: Text(label),
      trailing: Text(value, style: theme.textTheme.bodyMedium),
    );

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );

    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: Icon(
                compatible ? Icons.check_circle_outline : Icons.error_outline,
                color:
                    compatible
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
              ),
              title: Text(
                compatible
                    ? l10n.syncServerCompatible
                    : l10n.syncServerIncompatible,
              ),
              subtitle: Text(serverUrl.toString()),
            ),
            header(l10n.syncVersionsTitle),
            row(l10n.syncServerVersionLabel, info.serverVersion),
            row(
              l10n.syncProtocolLabel,
              l10n.syncProtocolValue(
                info.protocolVersion,
                ServerInfo.supportedProtocolVersion,
              ),
            ),
            header(l10n.syncFeaturesTitle),
            row(
              l10n.syncServerRegistrationLabel,
              info.registration ? l10n.syncOpen : l10n.syncClosed,
            ),
            row(
              l10n.syncServerEmailVerificationLabel,
              info.emailVerification ? l10n.syncOn : l10n.syncOff,
            ),
            row(
              l10n.syncServerPasswordResetLabel,
              info.passwordReset ? l10n.syncAvailable : l10n.syncUnavailable,
            ),
            header(l10n.syncLimitsTitle),
            row(l10n.syncServerMaxDevicesLabel, '${info.maxDevices}'),
            row(l10n.syncServerMaxEntitiesLabel, '${info.maxEntities}'),
            row(l10n.syncServerMaxEditsLabel, '${info.maxEditsPerRequest}'),
            row(l10n.syncServerMaxRequestLabel, _bytes(info.maxRequestBytes)),
          ],
        ),
      ),
    );
  }
}

/// Shows [ServerDetails] for a linked self-hosted server in a sheet.
Future<void> showServerDetails(
  BuildContext context,
  Uri serverUrl,
  FetchServerInfo fetchInfo,
) {
  final l10n = AppLocalizations.of(context)!;
  final check = fetchInfo(serverUrl)..ignore();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder:
        (context) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: FutureBuilder<ServerInfo>(
              future: check,
              builder: (context, snapshot) {
                final info = snapshot.data;
                if (info != null) {
                  return ServerDetails(serverUrl: serverUrl, info: info);
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final error = snapshot.error;
                return ListTile(
                  title: Text(serverUrl.toString()),
                  subtitle: Text(
                    error is SyncApiException
                        ? syncErrorMessage(l10n, error)
                        : l10n.syncServerUnavailable,
                  ),
                );
              },
            ),
          ),
        ),
  );
}
