/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:arclauncher/l10n/app_localizations.dart';

import '../weather_source.dart';
import 'arc_feedback_dialog.dart';
import 'arc_support_dialog.dart';

class LTvLauncherAboutDialog extends StatelessWidget {
  final PackageInfo packageInfo;
  final VoidCallback? onCheckForUpdates;

  LTvLauncherAboutDialog({
    Key? key,
    required this.packageInfo,
    this.onCheckForUpdates,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;

    return AboutDialog(
      applicationName: "AFLauncher",
      applicationVersion: "v${packageInfo.version} (${packageInfo.buildNumber})",
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.asset('assets/icon.png', width: 72, height: 72, fit: BoxFit.contain, filterQuality: FilterQuality.high),
      ),
      applicationLegalese: "Android TV customization by Ashik Faisal · GPL-3.0",
      children: [
        if (onCheckForUpdates != null)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              autofocus: true,
              onPressed: onCheckForUpdates,
              icon: const Icon(Icons.system_update_alt),
              label: Text(localizations.updateCheck),
            ),
          ),
        for (final kind in ArcFeedbackKind.values)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => ArcFeedbackDialog(kind: kind),
              ),
              child: Text(kind.label),
            ),
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const ArcSupportDialog(),
            ),
            icon: const Icon(Icons.favorite_border),
            label: const Text('Support AFLauncher'),
          ),
        ),
        const SizedBox(height: 24),
        Text(localizations.textAboutDialog("https://github.com/ashikfaisal123/AFLauncher")),
        const Text(
          'Upstream: Arc Launcher, LTvLauncher and FLauncher.\n'
          'Icons: Arcticons. Icon Match: U²-Netp and ONNX Runtime Web.\n'
          'Primary wallpaper and screensaver source: UHD Paper (uhdpaper.com).\n'
          'Optional wallpaper sources: Unsplash, Openverse, Reddit and compatible providers.\n'
          'TV design references: Projectivy Launcher and Diggz Xenon for Kodi.\n'
          'Full acknowledgments: github.com/ashikfaisal123/AFLauncher',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => showWeatherDataCredits(context),
            child: const Text('Weather data credits'),
          ),
        ),
      ],
    );
  }
}
