import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'arc_feedback_github.dart';

enum ArcFeedbackKind {
  bug('Report a bug', 'Bug'),
  feedback('Send feedback', 'Feedback');

  const ArcFeedbackKind(this.label, this.issuePrefix);
  final String label;
  final String issuePrefix;
}

Uri arcFeedbackIssueUri(ArcFeedbackKind kind, String title, String message, String version) =>
    Uri.https('github.com', '/ashikfaisal123/arclauncher-2.0/issues/new', {
      'title': '[${kind.issuePrefix}] ${title.trim()}',
      'body': '${message.trim()}\n\nArc Launcher: $version',
    });

class ArcFeedbackDialog extends StatefulWidget {
  const ArcFeedbackDialog({super.key, required this.kind, required this.version});

  final ArcFeedbackKind kind;
  final String version;

  @override
  State<ArcFeedbackDialog> createState() => _ArcFeedbackDialogState();
}

class _ArcFeedbackDialogState extends State<ArcFeedbackDialog> {
  static const _channel = MethodChannel('me.efesser.flauncher/method');
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _message = TextEditingController();
  bool _listening = false;
  bool _sending = false;
  int? _issueNumber;
  String? _status;

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _dictate() async {
    setState(() { _listening = true; _status = null; });
    try {
      final text = await _channel.invokeMethod<String>('arcFeedbackDictate');
      if (!mounted || text == null || text.trim().isEmpty) return;
      final combined = [_message.text.trim(), text.trim()].where((part) => part.isNotEmpty).join('\n');
      _message.text = combined.characters.take(1500).toString();
      _message.selection = TextSelection.collapsed(offset: _message.text.length);
    } on PlatformException {
      if (mounted) setState(() => _status = 'Voice input is unavailable. You can still type your message.');
    } finally {
      if (mounted) setState(() => _listening = false);
    }
  }

  Future<void> _openIssue() async {
    if (!_form.currentState!.validate()) return;
    final uri = arcFeedbackIssueUri(widget.kind, _title.text, _message.text, widget.version);
    try {
      final opened = await _channel.invokeMethod<bool>('arcOpenFeedbackIssue', uri.toString());
      if (opened == true) return;
    } on PlatformException {
      // Keep the draft open if there is no browser.
    }
    if (mounted) setState(() => _status = 'Could not open GitHub. Your draft is still here.');
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final issue = arcFeedbackIssueUri(widget.kind, _title.text, _message.text, widget.version);
    setState(() {
      _sending = true;
      _status = 'Connecting to GitHub…';
    });
    var posting = false;
    try {
      final authorized = await ArcFeedbackGitHub.authorize(
        isActive: () => mounted,
        showCode: (code) => setState(() => _status =
            'On a phone or computer, visit github.com/login/device and enter $code. '
            'Keep this screen open. Your message will send after authorization.'),
      );
      if (!mounted || !authorized) return;
      posting = true;
      setState(() => _status = 'Sending to GitHub…');
      final number = await ArcFeedbackGitHub.createIssue(
        issue.queryParameters['title']!, issue.queryParameters['body']!,
      );
      if (mounted) setState(() {
        _issueNumber = number;
        _status = 'Sent as GitHub issue #$number.';
      });
    } on ArcFeedbackException catch (error) {
      if (mounted) setState(() => _status = error.message);
    } on Exception {
      if (mounted) setState(() => _status = posting
          ? 'GitHub did not confirm the ticket. Check the issue tracker before retrying.'
          : 'Could not connect to GitHub. Your draft is still here.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Required' : null;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.kind.label),
    content: SizedBox(
      width: 560,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ArcFeedbackGitHub.clientId.isEmpty
                  ? 'GitHub issues are public. Review your draft on GitHub before submitting.'
                  : 'Your subject, details, and Arc version will appear in a public GitHub issue.'),
              TextFormField(controller: _title, enabled: !_sending && _issueNumber == null,
                  validator: _required, maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Subject')),
              TextFormField(controller: _message, enabled: !_sending && _issueNumber == null,
                  validator: _required, maxLength: 1500,
                  minLines: 3, maxLines: 5, decoration: const InputDecoration(labelText: 'Details')),
              OutlinedButton.icon(
                onPressed: _listening || _sending || _issueNumber != null ? null : _dictate,
                icon: const Icon(Icons.mic_none),
                label: Text(_listening ? 'Listening…' : 'Voice to text'),
              ),
              if (_status != null) Text(_status!),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
      if (_issueNumber == null)
        FilledButton(
          onPressed: _listening || _sending ? null
              : ArcFeedbackGitHub.clientId.isEmpty ? _openIssue : _send,
          child: Text(ArcFeedbackGitHub.clientId.isEmpty ? 'Review on GitHub' : 'Send'),
        ),
    ],
  );
}
