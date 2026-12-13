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

Future<ServerInfo> _fetchServerInfo(Uri baseUrl) async {
  final api = SyncApi(baseUrl);
  try {
    return await api.getInfo();
  } finally {
    api.close();
  }
}

/// Explains sync and lets the user check a server they choose.
class SyncServerPage extends StatefulWidget {
  const SyncServerPage({
    super.key,
    this.fetchInfo = _fetchServerInfo,
    this.sessionEnd,
    this.onDismissSessionEnd,
  });

  final FetchServerInfo fetchInfo;

  /// Why the server ended the previous session, if it did.
  final SyncSessionEnd? sessionEnd;
  final VoidCallback? onDismissSessionEnd;

  @override
  State<SyncServerPage> createState() => _SyncServerPageState();
}

class _SyncServerPageState extends State<SyncServerPage> {
  final _addressController = TextEditingController();
  bool _checking = false;
  bool _invalidAddress = false;
  ServerInfo? _info;
  Uri? _baseUrl;
  SyncApiException? _error;

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_checking) return;

    final Uri baseUrl;
    try {
      baseUrl = parseServerUrl(_addressController.text);
    } on FormatException {
      setState(() {
        _invalidAddress = true;
        _info = null;
        _error = null;
      });
      return;
    }

    setState(() {
      _checking = true;
      _invalidAddress = false;
      _info = null;
      _error = null;
    });
    try {
      final info = await widget.fetchInfo(baseUrl);
      if (!mounted) return;
      setState(() {
        _info = info;
        _baseUrl = baseUrl;
      });
    } on SyncApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  /// A changed address needs a new check before signing in.
  void _addressChanged(String _) {
    if (_info == null && _error == null && !_invalidAddress) return;
    setState(() {
      _info = null;
      _baseUrl = null;
      _error = null;
      _invalidAddress = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final info = _info;
    final error = _error;
    final baseUrl = _baseUrl;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.sessionEnd != null) ...[
            Card(
              color: theme.colorScheme.errorContainer,
              child: ListTile(
                title: Text(
                  widget.sessionEnd == SyncSessionEnd.accountDeleted
                      ? l10n.syncAccountDeletedNotice
                      : l10n.syncSessionRevokedNotice,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
                trailing: IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close),
                  color: theme.colorScheme.onErrorContainer,
                  onPressed: widget.onDismissSessionEnd,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(l10n.syncIntroBody),
          const SizedBox(height: 12),
          Text(l10n.syncIntroLocal),
          const SizedBox(height: 12),
          Text(l10n.syncIntroOperator),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _open(const SyncJoinPage()),
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(l10n.syncJoinTitle),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _addressController,
            enabled: !_checking,
            keyboardType: TextInputType.url,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.go,
            onChanged: _addressChanged,
            onSubmitted: (_) => _check(),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: l10n.syncServerAddressLabel,
              hintText: l10n.syncServerAddressHint,
              errorText: _invalidAddress ? l10n.syncServerAddressInvalid : null,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _checking ? null : _check,
            icon:
                _checking
                    ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.dns_outlined),
            label: Text(l10n.syncCheckServerBtn),
          ),
          const SizedBox(height: 24),
          if (error != null)
            Text(
              syncErrorMessage(l10n, error),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          if (info != null && !info.isCompatible)
            Text(
              l10n.syncServerIncompatible,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          if (info != null && info.isCompatible && baseUrl != null) ...[
            _ServerSummary(info: info),
            const SizedBox(height: 16),
            FilledButton(
              onPressed:
                  () => _open(SyncSignInPage(serverUrl: baseUrl, info: info)),
              child: Text(l10n.syncSignInBtn),
            ),
            const SizedBox(height: 8),
            if (info.registration)
              OutlinedButton(
                onPressed:
                    () =>
                        _open(SyncRegisterPage(serverUrl: baseUrl, info: info)),
                child: Text(l10n.syncCreateAccountBtn),
              )
            else
              Text(l10n.syncRegistrationClosed),
          ],
        ],
      ),
    );
  }
}

class _ServerSummary extends StatelessWidget {
  const _ServerSummary({required this.info});

  final ServerInfo info;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    Widget row(String label, String value) =>
        ListTile(dense: true, title: Text(label), trailing: Text(value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(l10n.syncServerCompatible),
            ),
            row(l10n.syncServerVersionLabel, info.serverVersion),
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
            row(l10n.syncServerMaxDevicesLabel, '${info.maxDevices}'),
            row(l10n.syncServerMaxEntitiesLabel, '${info.maxEntities}'),
          ],
        ),
      ),
    );
  }
}
