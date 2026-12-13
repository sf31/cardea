import 'package:cardea/data/sync/invitation.dart';
import 'package:cardea/data/sync/server_info.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_forms.dart';
import 'package:cardea/ui/sync/sync_page.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

/// Opens the confirmation for [invitation] on top of the current screen.
Future<void> openInvitation(NavigatorState navigator, Invitation invitation) {
  return navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => SyncJoinConfirmPage(invitation: invitation),
    ),
  );
}

/// Lets a signed-out device join with an invitation, by QR code or link.
class SyncJoinPage extends StatefulWidget {
  const SyncJoinPage({super.key});

  @override
  State<SyncJoinPage> createState() => _SyncJoinPageState();
}

class _SyncJoinPageState extends State<SyncJoinPage> {
  final _link = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _open(String? text) {
    if (text == null) return;
    final invitation = Invitation.tryParse(text);
    if (invitation == null) {
      setState(
        () => _error = AppLocalizations.of(context)!.syncInvitationInvalid,
      );
      return;
    }
    setState(() => _error = null);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SyncJoinConfirmPage(invitation: invitation),
      ),
    );
  }

  Future<void> _scan() async {
    final value = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _InvitationScanner()),
    );
    if (mounted) _open(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncJoinTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.syncJoinBody),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _scan,
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(l10n.syncScanInvitationBtn),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _link,
            keyboardType: TextInputType.url,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: _open,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: l10n.syncInvitationLinkLabel,
              hintText: 'cardea-sync://link?…',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => _open(_link.text),
            child: Text(l10n.syncContinueBtn),
          ),
        ],
      ),
    );
  }
}

/// Reads the first QR code and returns its text.
class _InvitationScanner extends StatefulWidget {
  const _InvitationScanner();

  @override
  State<_InvitationScanner> createState() => _InvitationScannerState();
}

class _InvitationScannerState extends State<_InvitationScanner> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _detect(BarcodeCapture capture) {
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (_done || value == null) return;
    _done = true;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncScanInvitationBtn)),
      body: MobileScanner(controller: _controller, onDetect: _detect),
    );
  }
}

/// Confirms the server before claiming an invitation, then joins.
class SyncJoinConfirmPage extends StatefulWidget {
  const SyncJoinConfirmPage({super.key, required this.invitation});

  final Invitation invitation;

  @override
  State<SyncJoinConfirmPage> createState() => _SyncJoinConfirmPageState();
}

class _SyncJoinConfirmPageState extends State<SyncJoinConfirmPage> {
  final _formKey = GlobalKey<FormState>();
  final _deviceName = TextEditingController();
  late final SyncApi _api;
  ServerInfo? _info;
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = context.read<SyncAccountViewModel>().apiFor(
      widget.invitation.serverUrl,
    );
    _checkServer();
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
    _deviceName.dispose();
    super.dispose();
  }

  Future<void> _checkServer() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final info = await _api.getInfo();
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _info = info;
        if (!info.isCompatible) _error = l10n.syncServerIncompatible;
      });
    } on SyncApiException catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      setState(() => _error = syncErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    final account = context.read<SyncAccountViewModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final deviceName = _deviceName.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final grant = await _api.claimDeviceLink(
        code: widget.invitation.code,
        deviceName: deviceName,
      );
      await account.signedIn(
        serverUrl: widget.invitation.serverUrl,
        grant: grant,
        deviceName: deviceName,
      );
      navigator.popUntil(
        (route) => route.settings.name == SyncPage.routeName || route.isFirst,
      );
      messenger.showSnackBar(SnackBar(content: Text(l10n.syncJoined)));
    } on SyncApiException catch (error) {
      if (mounted) setState(() => _error = syncErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final linked = context.watch<SyncAccountViewModel>().session != null;
    final canJoin = !linked && (_info?.isCompatible ?? false);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncJoinTitle)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              l10n.syncJoinConfirmTitle(widget.invitation.serverUrl.host),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(widget.invitation.serverUrl.toString()),
            const SizedBox(height: 16),
            if (linked)
              Text(l10n.syncAlreadyLinked)
            else ...[
              Text(l10n.syncIntroBody),
              const SizedBox(height: 12),
              Text(l10n.syncIntroOperator),
              const SizedBox(height: 24),
              DeviceNameField(controller: _deviceName, enabled: canJoin),
              const SizedBox(height: 16),
              BusyButton(
                label:
                    canJoin || _info == null && _error == null
                        ? l10n.syncJoinBtn
                        : l10n.retryBtnLabel,
                busy: _busy,
                onPressed: canJoin ? _join : _checkServer,
              ),
            ],
            SyncErrorText(_error),
          ],
        ),
      ),
    );
  }
}
