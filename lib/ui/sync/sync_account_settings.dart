import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_forms.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Changes the household password. Pops with `true` once changed.
class SyncChangePasswordPage extends StatefulWidget {
  const SyncChangePasswordPage({super.key});

  @override
  State<SyncChangePasswordPage> createState() => _SyncChangePasswordPageState();
}

class _SyncChangePasswordPageState extends State<SyncChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _passwordAgain = TextEditingController();
  bool _disconnectOthers = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _passwordAgain.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    final account = context.read<SyncAccountViewModel>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await account.authenticated(
        (api, token) => api.changePassword(
          token,
          currentPassword: _current.text,
          newPassword: _password.text,
          disconnectOthers: _disconnectOthers,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on SyncApiException catch (error) {
      if (mounted) {
        setState(() => _error = syncPasswordErrorMessage(l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncChangePasswordTitle)),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.syncChangePasswordBody),
              const SizedBox(height: 24),
              PasswordField(
                controller: _current,
                label: l10n.syncCurrentPasswordLabel,
                enabled: !_busy,
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                label: l10n.syncNewPasswordLabel,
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
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.syncDisconnectOthersOption),
                subtitle: Text(l10n.syncDisconnectOthersOptionBody),
                value: _disconnectOthers,
                onChanged:
                    _busy
                        ? null
                        : (value) => setState(() => _disconnectOthers = value),
              ),
              const SizedBox(height: 16),
              BusyButton(
                label: l10n.syncChangePasswordBtn,
                busy: _busy,
                onPressed: _submit,
              ),
              SyncErrorText(_error),
            ],
          ),
        ),
      ),
    );
  }
}

/// Changes the household email address, confirming it with an emailed
/// code when the server asks for one. Pops with `true` once changed.
class SyncChangeEmailPage extends StatefulWidget {
  const SyncChangeEmailPage({super.key});

  @override
  State<SyncChangeEmailPage> createState() => _SyncChangeEmailPageState();
}

class _SyncChangeEmailPageState extends State<SyncChangeEmailPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  /// The new address a code was sent to.
  String? _codeSentTo;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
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
      if (mounted) {
        setState(() => _error = syncPasswordErrorMessage(l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _request({bool resend = false}) async {
    if (!resend && !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    final account = context.read<SyncAccountViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final email = _codeSentTo ?? _email.text.trim().toLowerCase();
    await _run(() async {
      final expiresAt = await account.authenticated(
        (api, token) =>
            api.changeEmail(token, email: email, password: _password.text),
      );
      if (expiresAt == null) {
        // This server applies the change without a code.
        await account.emailChanged(email);
        navigator.pop(true);
      } else if (resend) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.syncCodeResent)));
      } else if (mounted) {
        setState(() => _codeSentTo = email);
      }
    });
  }

  Future<void> _confirm() async {
    final email = _codeSentTo;
    if (email == null || !_formKey.currentState!.validate()) return;
    final account = context.read<SyncAccountViewModel>();
    final navigator = Navigator.of(context);
    await _run(() async {
      await account.authenticated(
        (api, token) => api.confirmEmail(
          token,
          email: email,
          code: normalizeCode(_code.text)!,
        ),
      );
      await account.emailChanged(email);
      navigator.pop(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final codeSentTo = _codeSentTo;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncChangeEmailTitle)),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (codeSentTo == null) ...[
                Text(l10n.syncChangeEmailBody),
                const SizedBox(height: 24),
                EmailField(
                  controller: _email,
                  enabled: !_busy,
                  label: l10n.syncNewEmailLabel,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _password,
                  label: l10n.syncPasswordLabel,
                  enabled: !_busy,
                ),
                const SizedBox(height: 16),
                BusyButton(
                  label: l10n.syncContinueBtn,
                  busy: _busy,
                  onPressed: _request,
                ),
              ] else ...[
                Text(l10n.syncEmailCodeSentBody(codeSentTo)),
                const SizedBox(height: 24),
                CodeField(controller: _code, enabled: !_busy),
                const SizedBox(height: 16),
                BusyButton(
                  label: l10n.syncConfirmEmailBtn,
                  busy: _busy,
                  onPressed: _confirm,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy ? null : () => _request(resend: true),
                  child: Text(l10n.syncResendCodeBtn),
                ),
                TextButton(
                  onPressed:
                      _busy
                          ? null
                          : () => setState(() {
                            _codeSentTo = null;
                            _code.clear();
                            _error = null;
                          }),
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

/// Asks for the password, deletes the household account and unlinks this
/// device. Local data stays.
Future<void> deleteHouseholdAccount(BuildContext context) async {
  final l10n = AppLocalizations.of(context)!;
  final account = context.read<SyncAccountViewModel>();
  final password = await askPassword(
    context,
    title: l10n.syncDeleteAccountTitle,
    body: l10n.syncDeleteAccountBody,
    confirmLabel: l10n.syncDeleteAccountBtn,
  );
  if (password == null) return;
  try {
    await account.authenticated(
      (api, token) => api.deleteAccount(token, password: password),
    );
    await account.sessionEnded(SyncSessionEnd.accountDeleted);
  } on SyncApiException catch (error) {
    if (context.mounted) {
      showSyncError(context, syncPasswordErrorMessage(l10n, error));
    }
  }
}
