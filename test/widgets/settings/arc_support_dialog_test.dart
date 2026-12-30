import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/widgets/settings/arc_support_dialog.dart';
import 'package:arclauncher/widgets/settings/flauncher_about_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('me.efesser.flauncher/method');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('About places support immediately after Send feedback', (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: LTvLauncherAboutDialog(
        packageInfo: PackageInfo(
          appName: 'Arc Launcher 2.0',
          packageName: 'local.minipc.arc',
          version: '2.1.43',
          buildNumber: '1',
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final support = find.text('Support Arc Launcher');
    final feedback = find.text('Send feedback');
    expect(tester.getTopLeft(support).dy, greaterThan(tester.getTopLeft(feedback).dy));
    await tester.ensureVisible(support);
    await tester.tap(support);
    await tester.pumpAndSettle();

    expect(find.byType(ArcSupportDialog), findsOneWidget);
    expect(find.text(ArcSupportDialog.paymentUrl), findsOneWidget);
    expect(find.bySemanticsLabel('QR code for the Arc Launcher Stripe donation page'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('Opens only the configured checkout and handles unavailable browsers', (tester) async {
    MethodCall? received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return false;
    });
    await tester.pumpWidget(const MaterialApp(home: ArcSupportDialog()));
    await tester.pumpAndSettle();
    expect(received, isNull); // No checkout is opened automatically.
    await tester.tap(find.text('Open payment page'));
    await tester.pumpAndSettle();
    expect(received?.method, 'arcOpenSupportPaymentPage');
    expect(received?.arguments, ArcSupportDialog.paymentUrl);
    expect(find.text('No compatible browser found. Scan the QR code with your phone.'), findsOneWidget);
  });

  testWidgets('Copies the complete Stripe payment URL', (tester) async {
    MethodCall? clipboardCall;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboardCall = call;
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ArcSupportDialog()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();

    expect(clipboardCall?.arguments, {'text': ArcSupportDialog.paymentUrl});
    expect(find.text('Payment link copied.'), findsOneWidget);
  });
}
