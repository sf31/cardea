import 'package:barcode_widget/barcode_widget.dart';
import 'package:cardea/data/sync/invitation.dart';
import 'package:cardea/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Shows a single-use invitation as a QR code and a link to share.
class SyncInvitationPage extends StatelessWidget {
  const SyncInvitationPage({
    super.key,
    required this.invitation,
    required this.expiresAt,
  });

  final Invitation invitation;
  final DateTime expiresAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final link = invitation.toUri().toString();
    final time = DateFormat.Hm(
      Localizations.localeOf(context).toString(),
    ).format(expiresAt);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncAddDeviceTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l10n.syncInvitationBody),
          const SizedBox(height: 24),
          Center(
            child: Container(
              // A light quiet zone keeps the code readable in dark mode.
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: BarcodeWidget(
                barcode: Barcode.qrCode(),
                data: link,
                width: 240,
                height: 240,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.syncInvitationExpires(time),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          FilledButton.tonalIcon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: link));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.copiedToClipboardLabel)),
              );
            },
            icon: const Icon(Icons.copy),
            label: Text(l10n.syncCopyLinkBtn),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.syncInvitationLinkWarning,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
