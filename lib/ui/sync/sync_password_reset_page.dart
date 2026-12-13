import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_forms.dart';
import 'package:cardea/ui/sync/sync_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Sets a new household password with a code emailed by the server, then
/// signs this device in with it. Every other device is signed out.
class SyncPasswordResetPage extends StatefulWidget {
  const SyncPasswordResetPage({
    super.key,
    required this.serverUrl,
    this.email = '',
  });

  final Uri serverUrl;
  final String email;

  @override
  State<SyncPasswordResetPage> createState() => _SyncPasswordResetPageState();
}

class _SyncPasswordResetPageState extends State<SyncPasswordResetPage> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _passwordAgain = TextEditingController();
  final _deviceName = TextEditingController();
  late final SyncApi _api;
  bool _busy = false;
  String? _error;

  /// The address a code was sent to.
  String? _codeSentTo;

  /// Set once the server accepted the new password, so a failed sign-in
  /// can be retried without the code, which is single-use.
  bool _passwordReset = false;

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

  Future<void> _sendCode({bool resend = false}) async {
    if (!resend && !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final email = _codeSentTo ?? _email.text.trim().toLowerCase();
    await _run(() async {
      await _api.requestPasswordReset(email);
      if (resend) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.syncCodeResent)));
      } else if (mounted) {
        setState(() => _codeSentTo = email);
      }
    });
  }

  Future<void> _reset() async {
    final email = _codeSentTo;
    if (email == null || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    final account = context.read<SyncAccountViewModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final deviceName = _deviceName.text.trim();
    await _run(() async {
      if (!_passwordReset) {
        await _api.confirmPasswordReset(
          email: email,
          code: normalizeCode(_code.text)!,
          newPassword: _password.text,
        );
        if (mounted) setState(() => _passwordReset = true);
      }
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
      navigator.popUntil(
        (route) => route.settings.name == SyncPage.routeName || route.isFirst,
      );
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.syncPasswordResetDone)),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final codeSentTo = _codeSentTo;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncResetPasswordTitle)),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (codeSentTo == null) ...[
                Text(l10n.syncResetPasswordBody),
                const SizedBox(height: 24),
                EmailField(controller: _email, enabled: !_busy),
                const SizedBox(height: 16),
                BusyButton(
                  label: l10n.syncSendCodeBtn,
                  busy: _busy,
                  onPressed: _sendCode,
                ),
              ] else ...[
                Text(l10n.syncResetCodeSentBody(codeSentTo)),
                const SizedBox(height: 24),
                if (!_passwordReset) ...[
                  CodeField(controller: _code, enabled: !_busy),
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
                  const SizedBox(height: 16),
                ],
                DeviceNameField(controller: _deviceName, enabled: !_busy),
                const SizedBox(height: 16),
                BusyButton(
                  label:
                      _passwordReset
                          ? l10n.syncSignInBtn
                          : l10n.syncResetPasswordBtn,
                  busy: _busy,
                  onPressed: _reset,
                ),
                if (!_passwordReset) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy ? null : () => _sendCode(resend: true),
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
              ],
              SyncErrorText(_error),
            ],
          ),
        ),
      ),
    );
  }
}
