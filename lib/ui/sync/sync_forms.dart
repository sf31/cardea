import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Only the exact official endpoint gets the Cardea name.
String syncServerName(Uri server) =>
    server == cardeaServer ? 'Cardea' : server.toString();

/// A message for a failed sync request.
String syncErrorMessage(AppLocalizations l10n, SyncApiException error) {
  switch (error.code) {
    case SyncApiException.unreachable:
      return l10n.syncServerUnreachable;
    case 'invalid_credentials':
      return l10n.syncInvalidCredentials;
    case 'invalid_verification_code':
    case 'invalid_reset_code':
      return l10n.syncInvalidCode;
    case 'invalid_link_code':
      return l10n.syncInvitationExpired;
    case 'email_taken':
      return l10n.syncEmailTaken;
    case 'device_limit_reached':
      return l10n.syncDeviceLimitReached;
    case 'feature_disabled':
      return l10n.syncFeatureDisabled;
    case 'account_deleted':
      return l10n.syncAccountDeleted;
    case 'rate_limited':
      final seconds = error.retryAfter;
      return seconds == null
          ? l10n.syncRateLimited
          : l10n.syncRateLimitedSeconds(seconds);
    case 'service_unavailable':
    case 'internal_error':
      return l10n.syncServerUnavailable;
    case 'invalid_request':
      return l10n.syncInvalidRequest;
    default:
      return l10n.syncNotACardeaServer;
  }
}

/// Like [syncErrorMessage], for requests that only confirm the password.
String syncPasswordErrorMessage(
  AppLocalizations l10n,
  SyncApiException error,
) =>
    error.code == 'invalid_credentials'
        ? l10n.syncWrongPassword
        : syncErrorMessage(l10n, error);

void showSyncError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Asks for the household password; resolves to `null` on cancel.
Future<String?> askPassword(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) {
  return showDialog<String>(
    context: context,
    builder:
        (context) => _TextDialog(
          title: title,
          body: body,
          confirmLabel: confirmLabel,
          field:
              (controller, l10n) => PasswordField(
                controller: controller,
                label: l10n.syncPasswordLabel,
              ),
        ),
  );
}

/// Asks for a device name; resolves to the trimmed name or `null`.
Future<String?> askDeviceName(BuildContext context, String current) async {
  final l10n = AppLocalizations.of(context)!;
  final name = await showDialog<String>(
    context: context,
    builder:
        (context) => _TextDialog(
          title: l10n.syncRenameDeviceTitle,
          confirmLabel: l10n.saveBtnLabel,
          initialText: current,
          field: (controller, _) => DeviceNameField(controller: controller),
        ),
  );
  return name?.trim();
}

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.confirmLabel,
    required this.field,
    this.body,
    this.initialText = '',
  });

  final String title;
  final String? body;
  final String confirmLabel;
  final String initialText;
  final Widget Function(TextEditingController, AppLocalizations) field;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final body = widget.body;
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (body != null) ...[Text(body), const SizedBox(height: 16)],
            widget.field(_controller, l10n),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelBtnLabel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}

/// A suggested, editable name for this device.
String defaultDeviceName(AppLocalizations l10n) =>
    defaultTargetPlatform == TargetPlatform.iOS
        ? l10n.syncDeviceNameIos
        : l10n.syncDeviceNameAndroid;

String? validateEmail(AppLocalizations l10n, String? value) {
  final email = (value ?? '').trim();
  final at = email.indexOf('@');
  if (email.length > 254 || at < 1 || at == email.length - 1) {
    return l10n.syncEmailInvalid;
  }
  return null;
}

String? validatePassword(AppLocalizations l10n, String? value) {
  final length = (value ?? '').length;
  if (length < 8 || length > 128) return l10n.syncPasswordLength;
  return null;
}

String? validateDeviceName(AppLocalizations l10n, String? value) {
  final length = (value ?? '').trim().length;
  if (length < 1 || length > 80) return l10n.syncDeviceNameLength;
  return null;
}

/// Emailed codes are six digits. Servers from before that change send eight
/// letters and digits, still accepted until every server is updated.
final _codePattern = RegExp(
  r'^([0-9]{6}|[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8})$',
);

/// The code as the server expects it, or `null` when it cannot be valid.
String? normalizeCode(String? value) {
  final code = (value ?? '').trim().toUpperCase();
  return _codePattern.hasMatch(code) ? code : null;
}

class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.controller,
    this.enabled = true,
    this.label,
  });

  final TextEditingController controller;
  final bool enabled;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      autofillHints: const [AutofillHints.email],
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        labelText: label ?? l10n.syncEmailLabel,
      ),
      validator: (value) => validateEmail(l10n, value),
    );
  }
}

/// A password input with a button that shows or hides what was typed.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.enabled = true,
    this.validator,
    this.isNew = false,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final bool isNew;
  final FormFieldValidator<String>? validator;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: !_visible,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        labelText: widget.label,
        suffixIcon: IconButton(
          tooltip: _visible ? l10n.syncHidePassword : l10n.syncShowPassword,
          icon: Icon(
            _visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
          onPressed:
              widget.enabled
                  ? () => setState(() => _visible = !_visible)
                  : null,
        ),
      ),
      validator: widget.validator ?? (value) => validatePassword(l10n, value),
    );
  }
}

class DeviceNameField extends StatelessWidget {
  const DeviceNameField({
    super.key,
    required this.controller,
    this.enabled = true,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TextFormField(
      controller: controller,
      enabled: enabled,
      maxLength: 80,
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        labelText: l10n.syncDeviceNameLabel,
        helperText: l10n.syncDeviceNameHelp,
      ),
      validator: (value) => validateDeviceName(l10n, value),
    );
  }
}

/// A filled button that shows progress while [busy].
/// The 8-character code from a verification or reset email.
class CodeField extends StatelessWidget {
  const CodeField({super.key, required this.controller, this.enabled = true});

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TextFormField(
      controller: controller,
      enabled: enabled,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        labelText: l10n.syncCodeLabel,
      ),
      validator:
          (value) => normalizeCode(value) == null ? l10n.syncCodeInvalid : null,
    );
  }
}

class BusyButton extends StatelessWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child:
          busy
              ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
              : Text(label),
    );
  }
}

/// An error message in the theme's error colour, or nothing.
class SyncErrorText extends StatelessWidget {
  const SyncErrorText(this.message, {super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}
