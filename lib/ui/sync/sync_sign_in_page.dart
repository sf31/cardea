import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_forms.dart';
import 'package:cardea/ui/sync/sync_page.dart';
import 'package:cardea/ui/sync/sync_password_reset_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Signs this device in to an existing household account.
class SyncSignInPage extends StatefulWidget {
  const SyncSignInPage({
    super.key,
    required this.serverUrl,
    required this.info,
  });

  final Uri serverUrl;
  final ServerInfo info;

  @override
  State<SyncSignInPage> createState() => _SyncSignInPageState();
}

class _SyncSignInPageState extends State<SyncSignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _deviceName = TextEditingController();
  late final SyncApi _api;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = context.read<SyncAccountViewModel>().apiFor(widget.serverUrl);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deviceName.text.isEmpty) {
      _deviceName.text = defaultDeviceName(AppLocalizations.of(context)!);
    }
  }

  @override
  void dispose() {
    _api.close();
    _email.dispose();
    _password.dispose();
    _deviceName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;

    final l10n = AppLocalizations.of(context)!;
    final account = context.read<SyncAccountViewModel>();
    final email = _email.text.trim().toLowerCase();
    final deviceName = _deviceName.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final grant = await _api.signIn(
        email: email,
        password: _password.text,
        deviceName: deviceName,
      );
      await account.signedIn(
        serverUrl: widget.serverUrl,
        grant: grant,
        deviceName: deviceName,
        email: email,
      );
      // Back to the Sync page, which now shows the account.
      if (mounted) {
        Navigator.of(context).popUntil(
          (route) => route.settings.name == SyncPage.routeName || route.isFirst,
        );
      }
    } on SyncApiException catch (error) {
      if (mounted) setState(() => _error = syncErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncSignInTitle)),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.syncSignInBody(syncServerName(widget.serverUrl))),
              const SizedBox(height: 8),
              Text(
                l10n.syncIntroOperator,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              EmailField(controller: _email, enabled: !_busy),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                label: l10n.syncPasswordLabel,
                enabled: !_busy,
              ),
              const SizedBox(height: 16),
              DeviceNameField(controller: _deviceName, enabled: !_busy),
              const SizedBox(height: 16),
              BusyButton(
                label: l10n.syncSignInBtn,
                busy: _busy,
                onPressed: _submit,
              ),
              if (widget.info.passwordReset)
                TextButton(
                  onPressed:
                      _busy
                          ? null
                          : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder:
                                  (_) => SyncPasswordResetPage(
                                    serverUrl: widget.serverUrl,
                                    email: _email.text.trim(),
                                  ),
                            ),
                          ),
                  child: Text(l10n.syncForgotPasswordBtn),
                ),
              SyncErrorText(_error),
            ],
          ),
        ),
      ),
    );
  }
}
