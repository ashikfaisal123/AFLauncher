import 'package:flutter/material.dart';

enum ArcFeedbackKind {
  bug('Report a bug'),
  feedback('Send feedback');

  const ArcFeedbackKind(this.label);
  final String label;
}

class ArcFeedbackDialog extends StatelessWidget {
  const ArcFeedbackDialog({super.key, required this.kind});

  final ArcFeedbackKind kind;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(kind.label),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Scan with your phone camera to open the Anonymeter form.'),
        const SizedBox(height: 16),
        Image.asset(
          'assets/anonymeter-feedback-qr.png',
          width: 296,
          height: 296,
          filterQuality: FilterQuality.none,
          semanticLabel: 'QR code for the Arc Launcher Anonymeter form',
        ),
        const SizedBox(height: 12),
        const Text('anonymeter.com/f/j7jukyn5zp', textAlign: TextAlign.center),
      ],
    ),
    actions: [
      TextButton(
        autofocus: true,
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Close'),
      ),
    ],
  );
}
