import 'dart:async';
import 'dart:io';

import 'companion_pairing.dart';

/// Runs only while the TV's Phone sharing screen is open.
class CompanionServer {
  CompanionServer(this.directory, this.onChanged);

  final Directory directory;
  final void Function() onChanged;
  final pairing = CompanionPairing();
  HttpServer? _server;
  bool _receiving = false;
  bool _closed = false;
  bool approvalPending = false;
  File? media;
  bool isVideo = false;
  static const _maxBytes = 100 * 1024 * 1024;

  Future<Uri> start(InternetAddress address) async {
    final server = await HttpServer.bind(address, 0);
    if (_closed) {
      await server.close(force: true);
      throw StateError('Phone sharing closed');
    }
    _server = server;
    server.listen(_handle);
    return Uri(scheme: 'http', host: address.address, port: server.port);
  }

  Future<void> close() async {
    _closed = true;
    pairing.revoke();
    await _server?.close(force: true);
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    response.headers
      ..set('Cache-Control', 'no-store')
      ..set('X-Content-Type-Options', 'nosniff')
      ..set(
        'Content-Security-Policy',
        "default-src 'none'; script-src 'unsafe-inline'; connect-src 'self'; base-uri 'none'; frame-ancestors 'none'",
      );
    try {
      final expectedHost = '${_server?.address.address}:${_server?.port}';
      if (request.headers.value('host') != expectedHost) {
        response.statusCode = 403;
      } else if (request.method == 'GET' && request.uri.path == '/') {
        response.headers.contentType = ContentType.html;
        response.write(_page);
      } else if (request.method == 'POST' && request.uri.path == '/pair') {
        final code = request.headers.value('x-af-code') ?? '';
        final token = pairing.requestPairing(code);
        if (token == null) {
          response.statusCode = 403;
        } else {
          approvalPending = true;
          response.write(token);
          onChanged();
        }
      } else if (request.method == 'POST' && request.uri.path == '/media') {
        final token = request.headers.value('x-af-session') ?? '';
        if (!pairing.authorizes(token)) {
          response.statusCode = 403;
        } else {
          await _receive(request, token);
        }
      } else {
        response.statusCode = 404;
      }
    } on Exception {
      response.statusCode = 400;
    } finally {
      await response.close();
    }
  }

  Future<void> _receive(HttpRequest request, String token) async {
    final response = request.response;
    final type = request.headers.contentType?.mimeType;
    const extensions = {
      'image/jpeg': 'jpg',
      'image/png': 'png',
      'image/webp': 'webp',
      'video/mp4': 'mp4',
      'video/webm': 'webm',
      'video/quicktime': 'mov',
    };
    final extension = extensions[type];
    if (extension == null) {
      response.statusCode = 415;
      return;
    }
    if (_receiving || media != null) {
      response.statusCode = 409;
      return;
    }
    if (request.contentLength <= 0 || request.contentLength > _maxBytes) {
      response.statusCode = 413;
      return;
    }
    _receiving = true;
    final file = File('${directory.path}/incoming.$extension');
    try {
      var size = 0;
      final output = await file.open(mode: FileMode.write);
      try {
        await for (final chunk in request.timeout(
          const Duration(seconds: 15),
        )) {
          size += chunk.length;
          if (size > _maxBytes || !pairing.authorizes(token)) {
            throw const FormatException('Transfer expired or too large');
          }
          await output.writeFrom(chunk);
        }
      } finally {
        await output.close();
      }
      if (size != request.contentLength || !pairing.authorizes(token)) {
        throw const FormatException('Incomplete transfer');
      }
      media = file;
      isVideo = type!.startsWith('video/');
      response.statusCode = 201;
      onChanged();
    } finally {
      if (media != file && await file.exists()) await file.delete();
      _receiving = false;
    }
  }

  Future<void> discard() async {
    final file = media;
    if (file != null) {
      await file.delete();
      media = null;
      onChanged();
    }
  }

  static const _page = '''
<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>AFLauncher Phone Sharing</title>
<h1>AFLauncher Phone Sharing</h1>
<form id="pair"><label>TV pairing code <input id="code" inputmode="numeric"
 pattern="[0-9]{6}" required maxlength="6"></label> <button>Pair</button></form>
<form id="share" hidden><label>Photo or video <input id="media" type="file"
 accept="image/jpeg,image/png,image/webp,video/mp4,video/webm,video/quicktime" required>
 </label> <button>Send to TV</button></form>
<p id="status" role="status"></p>
<script>
let session;
const find = id => document.getElementById(id);
const status = message => find('status').textContent = message;
find('pair').onsubmit = async event => {
  event.preventDefault();
  try {
    const response = await fetch('/pair', {method:'POST',
      headers:{'X-AF-Code':find('code').value}});
    if (!response.ok) { status('Check the code shown on the TV.'); return; }
    session = await response.text();
    find('pair').hidden = true;
    find('share').hidden = false;
    status('Approve this phone on the TV before sending a file.');
  } catch (_) { status('Could not reach the TV.'); }
};
find('share').onsubmit = async event => {
  event.preventDefault();
  const file = find('media').files[0];
  if (!file || file.size > 104857600) { status('Choose a file under 100 MB.'); return; }
  status('Sending to TV…');
  try {
    const response = await fetch('/media', {method:'POST', body:file,
      headers:{'X-AF-Session':session,'Content-Type':file.type}});
    status(response.ok ? 'Ready to review on the TV.' :
      response.status === 403 ? 'Approve pairing on the TV or open a new pairing session.' :
      response.status === 409 ? 'Review the previous file on the TV first.' :
      'Could not send this file. Try a different photo or video.');
  } catch (_) { status('Could not reach the TV.'); }
};
</script>
''';
}
