import 'dart:async';
import 'dart:io';
import 'dart:ui' show ImageDescriptor, ImmutableBuffer;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../providers/companion_server.dart';
import '../../providers/settings_service.dart';
import '../../providers/wallpaper_service.dart';
import '../arc_screensaver.dart';
import 'focusable_settings_tile.dart';
import 'settings_theme.dart';

class PhoneSharingPage extends StatefulWidget {
  const PhoneSharingPage({super.key});
  static const routeName = 'phone_sharing';

  @override
  State<PhoneSharingPage> createState() => _PhoneSharingPageState();
}

class _PhoneSharingPageState extends State<PhoneSharingPage> {
  CompanionServer? _server;
  Uri? _address;
  String? _code;
  String? _message;
  bool _busy = false;

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      final addresses = interfaces.expand((interface) => interface.addresses);
      final local = addresses.where((address) {
        final bytes = address.rawAddress;
        return bytes[0] == 10 ||
            (bytes[0] == 172 && bytes[1] >= 16 && bytes[1] <= 31) ||
            (bytes[0] == 192 && bytes[1] == 168);
      }).firstOrNull;
      if (local == null) throw StateError('No local network address');
      final directory = await (await getTemporaryDirectory()).createTemp(
        'phone-share-',
      );
      final server = CompanionServer(directory, () {
        if (mounted) setState(() {});
      });
      if (!mounted) {
        await server.close();
        return;
      }
      _server = server;
      _address = await server.start(local);
      _code = server.pairing.openPairing();
      _message = null;
    } catch (_) {
      await _server?.close();
      _server = null;
      _message =
          'Could not start sharing. Connect the TV to your home network.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    unawaited(_server?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final server = _server;
    final media = server?.media;
    return Column(
      children: [
        const SettingsPageHeader(title: 'Phone sharing'),
        Expanded(
          child: ListView(
            children: [
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_message!),
                ),
              if (server == null)
                FocusableSettingsTile(
                  autofocus: true,
                  title: Text(_busy ? 'Starting…' : 'Start phone sharing'),
                  subtitle: const Text(
                    'Use a trusted home network. Leaving this screen stops sharing.',
                  ),
                  onPressed: () {
                    if (!_busy) unawaited(_start());
                  },
                ),
              if (server != null && _address != null) ...[
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SelectableText(
                    'Open on your phone\n$_address\n\nPairing code $_code',
                  ),
                ),
                if (server.approvalPending)
                  FocusableSettingsTile(
                    title: const Text('Approve phone'),
                    onPressed: () => setState(() {
                      server.approvalPending = false;
                      _message = server.pairing.approveOnTv()
                          ? 'Phone paired. Choose a file on your phone.'
                          : 'Code expired. Select New code to try again.';
                    }),
                  ),
                FocusableSettingsTile(
                  title: const Text('New code'),
                  onPressed: () => setState(() {
                    server.pairing.revoke();
                    server.approvalPending = false;
                    _code = server.pairing.openPairing();
                    _message = null;
                  }),
                ),
                if (media != null)
                  FocusableSettingsTile(
                    title: Text(
                      server.isVideo
                          ? 'Review received video'
                          : 'Review received photo',
                    ),
                    onPressed: () => _review(server, media),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _review(CompanionServer server, File file) async {
    if (_busy) return;
    final wallpaper = context.read<WallpaperService>();
    final settings = context.read<SettingsService>();
    setState(() => _busy = true);
    VideoPlayerController? player;
    ImageProvider? image;
    try {
      if (server.isVideo) {
        player = VideoPlayerController.file(file);
        await player.initialize().timeout(const Duration(seconds: 15));
        await player.setVolume(0);
        await player.setLooping(true);
        await player.play();
      } else {
        final photo = FileImage(file);
        image = photo;
        final bytes = await file.readAsBytes();
        final buffer = await ImmutableBuffer.fromUint8List(bytes);
        try {
          final descriptor = await ImageDescriptor.encoded(buffer);
          try {
            if (descriptor.width * descriptor.height > 40000000) {
              throw const FormatException('Photo is too large to preview');
            }
          } finally {
            descriptor.dispose();
          }
        } finally {
          buffer.dispose();
        }
      }
      if (!mounted) return;
      final selected = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Review shared media'),
          content: SizedBox(
            width: 480,
            height: 264,
            child: player == null
                ? Image(image: image!, fit: BoxFit.contain)
                : Center(
                    child: AspectRatio(
                      aspectRatio: player.value.aspectRatio,
                      child: VideoPlayer(player),
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'discard'),
              child: const Text('Discard'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'home'),
              child: const Text('Set as wallpaper'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'saver'),
              child: const Text('Set as screensaver'),
            ),
          ],
        ),
      );
      if (selected == 'home') {
        await wallpaper.importSharedMedia(file, video: server.isVideo);
      } else if (selected == 'saver') {
        await ArcScreensaver.importSharedMedia(
          settings,
          file,
          video: server.isVideo,
        );
      }
      if (selected != null) await server.discard();
    } catch (_) {
      if (mounted) {
        await server.discard();
        _message = 'Could not use the shared file.';
      }
    } finally {
      await player?.dispose();
      await image?.evict();
      if (mounted) setState(() => _busy = false);
    }
  }
}
