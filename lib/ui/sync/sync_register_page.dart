import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_forms.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Creates a household account. With email verification the address is sent
/// first, then the emailed code with the password and device name.
class SyncRegisterPage extends StatefulWidget {
  const SyncRegisterPage({
    super.key,
    required this.serverUrl,
    required this.info,
  });

  final Uri serverUrl;
  final ServerInfo info;

  @override
  State<SyncRegisterPage> createState() => _SyncRegisterPageState();
}

class _SyncRegisterPageState extends State<SyncRegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _passwordAgain = TextEditingController();
  final _deviceName = TextEditingController();
  late final SyncApi _api;
  bool _busy = false;
  String? _error;

  /// The address a code was sent to, once verification has started.
  String? _codeSentTo;

  bool get _verifies => widget.info.emailVerification;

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
    for (final controller in [
      _email,
      _code,
      _password,
      _passwordAgain,
      _deviceName,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on SyncApiException catch (error) {
      if (mounted) setState(() => _error = syncErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _email.text.trim().toLowerCase();
    await _run(() async {
      await _api.requestAccount(email);
      if (mounted) setState(() => _codeSentTo = email);
    });
  }

  Future<void> _resendCode() async {
    final email = _codeSentTo;
    if (email == null) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    await _run(() async {
      await _api.requestAccount(email);
      messenger.showSnackBar(SnackBar(content: Text(l10n.syncCodeResent)));
    });
  }

  void _changeEmail() {
    setState(() {
      _codeSentTo = null;
      _code.clear();
      _error = null;
    });
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    final account = context.read<SyncAccountViewModel>();
    final email = _codeSentTo ?? _email.text.trim().toLowerCase();
    final deviceName = _deviceName.text.trim();
    await _run(() async {
      final grant =
          _verifies
              ? await _api.confirmAccount(
                email: email,
                code: normalizeCode(_code.text)!,
                password: _password.text,
                deviceName: deviceName,
              )
              : await _api.createAccount(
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
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final codeSentTo = _codeSentTo;
    final askEmailOnly = _verifies && codeSentTo == null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncRegisterTitle)),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (codeSentTo == null) ...[
                Text(l10n.syncRegisterBody(widget.serverUrl.host)),
                const SizedBox(height: 24),
                EmailField(controller: _email, enabled: !_busy),
                const SizedBox(height: 16),
              ] else ...[
                Text(l10n.syncCodeSentBody(codeSentTo)),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _code,
                  enabled: !_busy,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: l10n.syncCodeLabel,
                  ),
                  validator:
                      (value) =>
                          normalizeCode(value) == null
                              ? l10n.syncCodeInvalid
                              : null,
                ),
                const SizedBox(height: 16),
              ],
              if (!askEmailOnly) ...[
                Text(l10n.syncSharedPasswordHint),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _password,
                  label: l10n.syncPasswordLabel,
                  enabled: !_busy,
                  isNew: true,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _passwordAgain,
                  label: l10n.syncPasswordAgainLabel,
                  enabled: !_busy,
                  isNew: true,
                  validator:
                      (value) =>
                          value == _password.text
                              ? null
                              : l10n.syncPasswordMismatch,
                ),
                const SizedBox(height: 16),
                DeviceNameField(controller: _deviceName, enabled: !_busy),
                const SizedBox(height: 16),
              ],
              BusyButton(
                label:
                    askEmailOnly
                        ? l10n.syncSendCodeBtn
                        : l10n.syncCreateAccountBtn,
                busy: _busy,
                onPressed: askEmailOnly ? _sendCode : _create,
              ),
              if (codeSentTo != null) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy ? null : _resendCode,
                  child: Text(l10n.syncResendCodeBtn),
                ),
                TextButton(
                  onPressed: _busy ? null : _changeEmail,
                  child: Text(l10n.syncChangeEmailBtn),
                ),
              ],
              SyncErrorText(_error),
            ],
          ),
        ),
      ),
    );
  }
}
