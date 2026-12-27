import 'package:arclauncher/widgets/settings/arc_feedback_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final kind in ArcFeedbackKind.values) {
    testWidgets('${kind.label} displays the Anonymeter QR code', (tester) async {
      await tester.pumpWidget(MaterialApp(home: ArcFeedbackDialog(kind: kind)));
      expect(find.text(kind.label), findsOneWidget);
      expect(find.text('anonymeter.com/f/j7jukyn5zp'), findsOneWidget);
      expect(find.bySemanticsLabel('QR code for the Arc Launcher Anonymeter form'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });
  }
}
