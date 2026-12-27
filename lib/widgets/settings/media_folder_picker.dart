import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../flauncher_channel.dart';

Future<void> selectMediaFolder(
  BuildContext context, {
  required bool pictures,
  required Future<void> Function(String folder) onSelected,
}) async {
  final media = pictures ? 'picture' : 'video';
  try {
    final channel = FLauncherChannel();
    final folder = await channel.pickMediaFolder();
    if (folder == null || !context.mounted) return;
    final entries = await channel.listFolderMedia(folder, pictures: pictures);
    if (!context.mounted) return;
    if (entries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No ${media}s found in that folder.')),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(pictures ? 'Picture folder' : 'Video folder'),
        content: Text('${entries.length} $media${entries.length == 1 ? '' : 's'} found'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Select this folder'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await onSelected(folder);
  } catch (error) {
    if (context.mounted && !(error is PlatformException && error.code == 'picker_busy')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error is PlatformException
            ? error.message ?? 'Could not open the $media folder.'
            : 'Could not use the $media folder.')),
      );
    }
  }
}
