import 'package:arclauncher/flauncher_channel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A voluntary, one-time tip. The payment itself is handled entirely by Stripe.
class ArcSupportDialog extends StatefulWidget {
  const ArcSupportDialog({super.key});

  static const paymentUrl = 'https://buy.stripe.com/5kQ14o7zN4rdaUw9HoeQM00';
  static const qrAsset = 'assets/arc-donation-qr.png';

  @override
  State<ArcSupportDialog> createState() => _ArcSupportDialogState();
}

class _ArcSupportDialogState extends State<ArcSupportDialog> {
  String? _status;

  Future<void> _openPaymentPage() async {
    var opened = false;
    try {
      opened = await FLauncherChannel.openSupportPaymentPage(
        ArcSupportDialog.paymentUrl,
      );
    } on PlatformException {
      // The QR and link remain available if the device cannot open a browser.
    } on MissingPluginException {
      // Also support devices/builds without the platform handler.
    }
    if (!mounted) return;
    setState(() {
      _status = opened
          ? null
          : 'No compatible browser found. Scan the QR code with your phone.';
    });
  }

  Future<void> _copyLink() async {
    String status;
    try {
      await Clipboard.setData(
        const ClipboardData(text: ArcSupportDialog.paymentUrl),
      );
      status = 'Payment link copied.';
    } on PlatformException {
      status = 'Could not copy the link. You can still scan the QR code.';
    } on MissingPluginException {
      status = 'Could not copy the link. You can still scan the QR code.';
    }
    if (!mounted) return;
    setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      icon: Icon(Icons.favorite_border, color: theme.colorScheme.primary),
      title: const Text('Support Arc Launcher 2.0'),
      scrollable: true,
      content: SizedBox(
        width: 536,
        child: Wrap(
          spacing: 24,
          runSpacing: 20,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 256,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  ArcSupportDialog.qrAsset,
                  width: 256,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                  semanticLabel: 'QR code for the Arc Launcher Stripe donation page',
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enjoying Arc Launcher?',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Help support ongoing development with an optional, one-time contribution.',
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Scan with your phone',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Choose your own amount. Pay with Google Pay, Apple Pay or card where available. No new account required.',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ArcSupportDialog.paymentUrl,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (_status != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(_status!),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        OutlinedButton.icon(
          onPressed: _copyLink,
          icon: const Icon(Icons.copy),
          label: const Text('Copy link'),
        ),
        FilledButton.icon(
          onPressed: _openPaymentPage,
          icon: const Icon(Icons.open_in_new),
          label: const Text('Open payment page'),
        ),
      ],
    );
  }
}
