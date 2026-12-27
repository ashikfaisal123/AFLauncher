import 'package:arclauncher/widgets/settings/arc_feedback_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds a public issue draft with encoded details and the Arc version', () {
    final uri = arcFeedbackIssueUri(
      ArcFeedbackKind.feedback, ' Theme & voice #1 ', 'Dark mode +\nSecond line', '2.1.36 (4246)',
    );
    expect(uri.host, 'github.com');
    expect(uri.path, '/ashikfaisal123/arclauncher-2.0/issues/new');
    expect(uri.queryParameters['title'], '[Feedback] Theme & voice #1');
    expect(uri.queryParameters['body'], 'Dark mode +\nSecond line\n\nArc Launcher: 2.1.36 (4246)');
  });
}
