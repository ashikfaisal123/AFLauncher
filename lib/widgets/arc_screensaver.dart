import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../flauncher_channel.dart';
import '../models/screensaver_widget_style.dart';
import '../providers/settings_service.dart';
import '../providers/uhd_paper_screensaver.dart';
import '../providers/video_folder_rotation.dart';
import '../providers/wallpaper_service.dart';
import 'home_widgets.dart';
import 'launcher_alternative_view.dart';
import 'screensaver_system_monitor.dart';
import 'tv_media_picker.dart';
import 'wallpaper_video_background.dart';

class ArcScreensaver extends StatefulWidget {
  const ArcScreensaver({
    super.key,
    this.widgetPreview,
    this.onBack,
    this.onMouseBack,
  });

  final SaverWidgetPreview? widgetPreview;
  final VoidCallback? onBack;
  final VoidCallback? onMouseBack;
  static bool _showing = false;

  static Future<void> show(BuildContext context) {
    if (_showing) return Future.value();
    final settings = context.read<SettingsService>();
    final wallpaper = context.read<WallpaperService>();
    final uhdPaper = context.read<UhdPaperScreensaver>();
    _showing = true;
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider.value(value: wallpaper),
            ChangeNotifierProvider.value(value: uhdPaper),
          ],
          child: const _ArcScreensaverSession(),
        ),
      ),
    ).whenComplete(() => _showing = false);
  }

  static Future<File> _mediaFile(bool video) async {
    final directory = await getApplicationSupportDirectory();
    return File('${directory.path}/arc_saver_${video ? "video" : "image"}');
  }

  static Future<void> selectMedia(
    BuildContext context, {
    required bool video,
  }) async {
    final settings = context.read<SettingsService>();
    final file = await _mediaFile(video);
    final pending = File('${file.path}.pending');
    File? staged;
    try {
      if (!context.mounted) return;
      if (video) {
        final channel = FLauncherChannel();
        final uri = await channel.pickWallpaperFile('video/*');
        if (uri == null) return;
        staged = File(await channel.stageWallpaperVideo(uri));
        await staged.copy(pending.path);
      } else {
        final media = await TvMediaPicker.show(context, mode: TvMediaPickerMode.image);
        if (media == null) return;
        if (media.path case final path? when await File(path).exists()) {
          await File(path).copy(pending.path);
        } else {
          final bytes = await FLauncherChannel().loadContentUriImage(media.uri);
          if (bytes.isEmpty) throw const FileSystemException('Empty image');
          await pending.writeAsBytes(bytes, flush: true);
        }
      }
      await pending.rename(file.path);
      await settings.setArcSaverBackground(video ? 'Video' : 'Photo or GIF');
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read the screensaver file.')),
        );
      }
    } finally {
      if (staged != null && await staged.exists()) await staged.delete();
      if (await pending.exists()) await pending.delete();
    }
  }

  static Future<void> importSharedMedia(
    SettingsService settings,
    File source, {
    required bool video,
  }) async {
    final file = await _mediaFile(video);
    final pending = File('${file.path}.shared');
    try {
      await source.copy(pending.path);
      await pending.rename(file.path);
      await settings.setArcSaverBackground(video ? 'Video' : 'Photo or GIF');
    } finally {
      if (await pending.exists()) await pending.delete();
    }
  }

  @override
  State<ArcScreensaver> createState() => _ArcScreensaverState();
}

class _ArcScreensaverState extends State<ArcScreensaver> {
  final _videoFolder = GlobalKey<_VideoFolderBackgroundState>();
  final _pictureFolder = GlobalKey<_VideoFolderBackgroundState>();
  final _slideshow = GlobalKey<_SaverSlideshowState>();
  late final _photoFile = ArcScreensaver._mediaFile(false);
  late final _videoFile = ArcScreensaver._mediaFile(true);
  String? _backgroundMode;
  ImageProvider? _sampledImage;
  Color? _wallpaperAccent;
  int _paletteRequest = 0;

  void nextItem() {
    switch (context.read<SettingsService>().arcSaverBackground) {
      case SettingsService.videoFolderSaverBackground:
        unawaited(_videoFolder.currentState?.next());
      case SettingsService.pictureFolderSaverBackground:
        unawaited(_pictureFolder.currentState?.next());
      case 'Slideshow':
        _slideshow.currentState?.next();
      case SettingsService.uhdPaperSaverBackground:
        unawaited(context.read<UhdPaperScreensaver>().next());
    }
  }

  T _value<T extends Object>(SaverWidgetKind kind, SaverWidgetField field, T saved) {
    final preview = widget.widgetPreview;
    return preview != null && preview.kind == kind && preview.field == field
        ? preview.value as T : saved;
  }

  SaverDateMode _dateMode(SettingsService settings) =>
      _value(SaverWidgetKind.date, SaverWidgetField.dateMode, settings.saverDateMode);

  bool _visible(SettingsService settings, SaverWidgetKind kind) {
    final preview = widget.widgetPreview;
    if (kind == SaverWidgetKind.date && preview?.field == SaverWidgetField.dateMode) {
      return _dateMode(settings) == SaverDateMode.independent;
    }
    if (preview?.kind == kind && preview?.field != SaverWidgetField.enabled) return true;
    return _value(kind, SaverWidgetField.enabled, settings.saverWidgetEnabled(kind));
  }

  void _sampleWallpaper(ImageProvider? image) {
    if (image == _sampledImage) return;
    _sampledImage = image;
    final request = ++_paletteRequest;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || request != _paletteRequest) return;
      final accent = image == null
          ? null
          : await WallpaperService.stillWallpaperAccent(image);
      if (mounted && request == _paletteRequest && accent != _wallpaperAccent) {
        setState(() => _wallpaperAccent = accent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final preview = widget.widgetPreview;
    final onBack = widget.onBack;
    final mode = settings.arcSaverBackground;
    if (_backgroundMode != mode) {
      _backgroundMode = mode;
      _sampledImage = null;
      _wallpaperAccent = null;
      _paletteRequest++;
    }
    final samplePalette = SaverWidgetKind.values.any((kind) =>
        _visible(settings, kind) &&
        _value(kind, SaverWidgetField.wallpaperBlend, settings.saverWidgetWallpaperBlend(kind)) > 0);
    if (samplePalette && mode == SettingsService.uhdPaperSaverBackground) {
      _sampleWallpaper(context.select<UhdPaperScreensaver, ImageProvider?>(
        (source) => source.image,
      ));
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        onPointerDown: (event) {
          if (event.kind == PointerDeviceKind.mouse && event.buttons & kBackMouseButton != 0) {
            widget.onMouseBack?.call();
          }
        },
        child: Focus(
        autofocus: preview == null,
        onKeyEvent: (_, event) {
          if (preview != null) return KeyEventResult.ignored;
          // Ignore the release of the key used to start the preview.
          if (event is KeyDownEvent) {
            final key = event.logicalKey;
            if (onBack != null && (key == LogicalKeyboardKey.escape ||
                key == LogicalKeyboardKey.goBack || key == LogicalKeyboardKey.gameButtonB)) {
              onBack();
            } else {
              Navigator.of(context).pop();
            }
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: preview == null ? () => Navigator.of(context).pop() : null,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _background(context, mode, samplePalette),
              ColoredBox(
                color: Colors.black.withValues(
                  alpha: settings.arcSaverDim / 100,
                ),
              ),
              for (final kind in SaverWidgetKind.values)
                if (_visible(settings, kind))
                  _widget(context, settings, kind),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _widget(BuildContext context, SettingsService settings, SaverWidgetKind kind) {
    final preview = widget.widgetPreview;
    T value<T extends Object>(SaverWidgetField field, T saved) => _value(kind, field, saved);
    final layout = value(SaverWidgetField.layout, settings.saverWidgetLayout(kind));
    final width = switch (kind) {
      SaverWidgetKind.weather => layout == 'Current conditions' ? 345.0 : 460.0,
      SaverWidgetKind.clock => 550.0,
      SaverWidgetKind.date => 420.0,
      SaverWidgetKind.photos => 300.0,
      SaverWidgetKind.system => 320.0,
    };
    final explicitWidth = value(SaverWidgetField.width, settings.saverWidgetWidth(kind));
    final explicitHeight = value(SaverWidgetField.height, settings.saverWidgetHeight(kind));
    final placement = value(SaverWidgetField.placement, settings.saverWidgetPlacement(kind));
    final contentAlignment = placement.contentAlignment;
    final homeAccent = context.select<WallpaperService, Color?>((service) => service.widgetAccent);
    final saverAccent = _backgroundMode == 'Black'
        ? const Color(0xFF909090)
        : _wallpaperAccent;
    final wallpaperAccent = saverAccent ?? homeAccent;
    final blend = value(SaverWidgetField.wallpaperBlend, settings.saverWidgetWallpaperBlend(kind)) / 100;
    final baseColor = value(SaverWidgetField.color, settings.saverWidgetColor(kind)).color ??
        HSLColor.fromColor(homeAccent ?? const Color(0xFF354060)).withLightness(.18).toColor();
    final color = kind == SaverWidgetKind.weather || wallpaperAccent == null ? baseColor
        : Color.lerp(baseColor,
            HSLColor.fromColor(wallpaperAccent).withLightness(.18).toColor(), blend)!;
    final theme = Theme.of(context);
    final textTint = wallpaperAccent == null ? null : Color.lerp(
      theme.colorScheme.onSurface,
      HSLColor.fromColor(wallpaperAccent).withLightness(.82).toColor(),
      blend,
    );
    final decoration = BoxDecoration(
      color: color.withValues(alpha: value(SaverWidgetField.backgroundOpacity, settings.saverWidgetOpacity(kind)) / 100),
      borderRadius: value(SaverWidgetField.shape, settings.saverWidgetShape(kind)).radius,
      border: kind != SaverWidgetKind.weather && value(SaverWidgetField.border, settings.saverWidgetBorder(kind))
          ? Border.all(color: Colors.white38) : null,
    );
    final contentOpacity = value(SaverWidgetField.contentOpacity, settings.saverWidgetTextOpacity(kind)).clamp(0, 100) / 100;
    final photoSeconds = value(SaverWidgetField.photoInterval, settings.saverPhotoWidgetSeconds);
    final Widget content = switch (kind) {
      SaverWidgetKind.weather => ScreensaverWeather(
        layout: layout,
        animate: value(SaverWidgetField.animation, settings.arcSaverWeatherAnimation),
        contentOpacity: contentOpacity,
        wallpaperBlend: blend,
        wallpaperAccent: saverAccent,
        contentAlignment: contentAlignment,
        decoration: explicitHeight == 0 ? decoration : const BoxDecoration(),
      ),
      SaverWidgetKind.clock => AlternativeLauncherView(
          compact: true,
          clockStyle: value(SaverWidgetField.clockStyle, settings.screensaverClockStyle),
          showDate: _dateMode(settings) == SaverDateMode.linked &&
              (preview?.kind != SaverWidgetKind.date || preview?.field == SaverWidgetField.dateMode),
      ),
      SaverWidgetKind.date => Align(
          alignment: contentAlignment.alignment,
          child: ScreensaverDateText(
            format: switch (layout) {
              'Full date' => 'EEEE, MMMM d',
              'Short date' => 'EEE, MMM d',
              'Weekday' => 'EEEE',
              'ISO date' => 'yyyy-MM-dd',
              _ => settings.dateFormat,
            },
            fontSize: 40,
          ),
      ),
      SaverWidgetKind.photos => SizedBox(
        height: width * 9 / 16,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: _SaverSlideshow(
            key: ValueKey(photoSeconds),
            seconds: photoSeconds,
            fit: layout == 'Fit entire photo' ? BoxFit.contain : BoxFit.cover,
            tint: wallpaperAccent?.withValues(alpha: blend * .22),
          ),
        ),
      ),
      SaverWidgetKind.system => ScreensaverSystemMonitor(layout: layout),
    };
    final Widget alignedContent = contentAlignment == WidgetContentAlignment.automatic ||
        (kind != SaverWidgetKind.system && kind != SaverWidgetKind.photos)
        ? content
        : Align(
            alignment: contentAlignment.alignment,
            child: FractionallySizedBox(widthFactor: .85, child: content),
          );
    final Widget contents = kind == SaverWidgetKind.weather ? content : Opacity(
      opacity: contentOpacity,
      child: textTint == null || blend == 0 ? alignedContent : Theme(
        data: theme.copyWith(textTheme: theme.textTheme.apply(
          bodyColor: textTint, displayColor: textTint,
        )),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: textTint),
          child: alignedContent,
        ),
      ),
    );
    final card = kind == SaverWidgetKind.weather || explicitHeight > 0 ? contents : DecoratedBox(
      decoration: decoration,
      child: Padding(padding: const EdgeInsets.all(12), child: contents),
    );
    return Align(
      key: ValueKey(kind),
      alignment: Alignment(
        placement.horizontal / 50 - 1,
        placement.vertical / 50 - 1,
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: DecoratedBox(
          decoration: explicitHeight > 0 ? decoration : const BoxDecoration(),
          child: SizedBox(
            width: explicitWidth > 0 ? explicitWidth.toDouble() : width * value(SaverWidgetField.size, settings.saverWidgetSize(kind)) / 100,
            height: explicitHeight > 0 ? explicitHeight.toDouble() : null,
            child: Padding(
              padding: EdgeInsets.all(explicitHeight > 0 && kind != SaverWidgetKind.weather ? 12 : 0),
              child: FittedBox(
                fit: BoxFit.contain,
                alignment: contentAlignment.alignment,
                child: SizedBox(width: width, child: card),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _background(BuildContext context, String mode, bool samplePalette) {
    if (mode == 'Black') return const SizedBox.expand();
    if (mode == SettingsService.videoFolderSaverBackground) {
      final options = context.select<SettingsService, VideoFolderOptions>(
        (settings) => settings.videoFolderOptions(true),
      );
      final plays = context.select<SettingsService, int>((settings) => settings.videoFolderPlayCount(true));
      return _VideoFolderBackground(key: _videoFolder, options: options, plays: plays);
    }
    if (mode == SettingsService.pictureFolderSaverBackground) {
      final settings = context.watch<SettingsService>();
      return _VideoFolderBackground(
        key: _pictureFolder,
        pictures: true,
        onPhoto: samplePalette ? _sampleWallpaper : null,
        options: (folder: settings.saverPictureFolder, category: '',
            seconds: settings.arcSaverSlideSeconds, shuffle: settings.saverPictureShuffle),
      );
    }
    if (mode == SettingsService.uhdPaperSaverBackground) {
      final interval = context.select<SettingsService, int>(
        (settings) => settings.uhdPaperOptions(screensaver: true).interval,
      );
      return _UhdPaperBackground(key: ValueKey(interval), minutes: interval);
    }
    if (mode == 'Slideshow') {
      final seconds = context.watch<SettingsService>().arcSaverSlideSeconds;
      return _SaverSlideshow(
        key: _slideshow,
        seconds: seconds,
        onPhoto: samplePalette ? _sampleWallpaper : null,
      );
    }
    if (mode == 'Wallpaper') {
      final wallpaper = context.watch<WallpaperService>();
      final uri = wallpaper.videoBackgroundUri;
      final video = wallpaper.wallpaperVideoFile;
      final image = wallpaper.wallpaper;
      if (uri != null)
        return WallpaperVideoBackground(key: ValueKey(uri), uri: uri);
      if (video != null)
        return WallpaperVideoBackground(
          key: ValueKey(wallpaper.wallpaperRevision),
          file: video,
        );
      if (image != null) return Image(image: image, fit: BoxFit.cover);
      return DecoratedBox(
        decoration: BoxDecoration(gradient: wallpaper.gradient.gradient),
      );
    }
    final video = mode == 'Video';
    return FutureBuilder<File>(
      future: video ? _videoFile : _photoFile,
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file == null || !file.existsSync()) return const SizedBox.expand();
        if (!video && samplePalette && mode == _backgroundMode) {
          _sampleWallpaper(FileImage(file));
        }
        return video
            ? WallpaperVideoBackground(file: file)
            : Image.file(
                file,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.expand(),
              );
      },
    );
  }
}

class _ArcScreensaverSession extends StatefulWidget {
  const _ArcScreensaverSession();

  @override
  State<_ArcScreensaverSession> createState() => _ArcScreensaverSessionState();
}

class _ArcScreensaverSessionState extends State<_ArcScreensaverSession> {
  static const _doubleBackInterval = Duration(milliseconds: 360);
  final _screensaver = GlobalKey<_ArcScreensaverState>();
  final _backClock = Stopwatch()..start();
  Timer? _exit;
  Duration? _lastBack;
  bool _lastWasMouse = false;

  void _onBack({bool mouse = false}) {
    final last = _lastBack;
    final now = _backClock.elapsed;
    // Android may deliver both a pointer button and a navigation event.
    if (last != null && mouse != _lastWasMouse && now - last < const Duration(milliseconds: 60)) return;
    _lastBack = now;
    _lastWasMouse = mouse;
    if (_exit?.isActive == true) {
      _exit!.cancel();
      _exit = null;
      _screensaver.currentState?.nextItem();
      return;
    }
    _exit = Timer(_doubleBackInterval, () {
      if (mounted && ModalRoute.isCurrentOf(context) == true) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _exit?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _onBack();
    },
    child: ArcScreensaver(
      key: _screensaver,
      onBack: _onBack,
      onMouseBack: () => _onBack(mouse: true),
    ),
  );
}

class _VideoFolderBackground extends StatefulWidget {
  const _VideoFolderBackground({super.key, required this.options, this.pictures = false, this.onPhoto, this.plays = 0});

  final VideoFolderOptions options;
  final bool pictures;
  final int plays;
  final ValueChanged<ImageProvider>? onPhoto;

  @override
  State<_VideoFolderBackground> createState() => _VideoFolderBackgroundState();
}

class _VideoFolderBackgroundState extends State<_VideoFolderBackground> {
  late final _rotation = VideoFolderRotation(pictures: widget.pictures);
  int _videoRun = 0;

  Future<void> next() => _rotation.next();

  VideoFolderOptions get _options {
    if (widget.pictures) return widget.options;
    final (folder: folder, category: category, shuffle: shuffle, seconds: _) = widget.options;
    return (folder: folder, category: category, shuffle: shuffle, seconds: 0);
  }

  Future<void> _videoEnded(String uri) async {
    await next();
    if (mounted && _rotation.current == uri) setState(() => _videoRun++);
  }

  @override
  void initState() {
    super.initState();
    _rotation.configure(_options);
  }

  @override
  void didUpdateWidget(_VideoFolderBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    _rotation.configure(_options);
  }

  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _rotation,
    builder: (context, child) {
      final uri = _rotation.current;
      if (uri == null) return const SizedBox.expand();
      if (widget.pictures) return _FolderPicture(key: ValueKey(uri), uri: uri, onPhoto: widget.onPhoto);
      return WallpaperVideoBackground(
        key: ValueKey((uri, _videoRun)),
        uri: uri,
        plays: widget.plays,
        onEnded: () => unawaited(_videoEnded(uri)),
      );
    },
  );
}

class _FolderPicture extends StatefulWidget {
  const _FolderPicture({super.key, required this.uri, this.onPhoto});

  final String uri;
  final ValueChanged<ImageProvider>? onPhoto;

  @override
  State<_FolderPicture> createState() => _FolderPictureState();
}

class _FolderPictureState extends State<_FolderPicture> {
  late final _image = _load();

  Future<ImageProvider?> _load() async {
    final bytes = await FLauncherChannel().loadContentUriImage(widget.uri);
    if (bytes.isEmpty) return null;
    final image = MemoryImage(bytes);
    if (mounted) widget.onPhoto?.call(image);
    return image;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ImageProvider?>(
    future: _image,
    builder: (context, snapshot) {
      final image = snapshot.data;
      if (image == null) return const SizedBox.expand();
      return SizedBox.expand(child: Image(
        image: image, fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.expand(),
      ));
    },
  );
}

class _UhdPaperBackground extends StatefulWidget {
  const _UhdPaperBackground({super.key, required this.minutes});
  final int minutes;

  @override
  State<_UhdPaperBackground> createState() => _UhdPaperBackgroundState();
}

class _UhdPaperBackgroundState extends State<_UhdPaperBackground> {
  late final Timer _rotation;

  @override
  void initState() {
    super.initState();
    final source = context.read<UhdPaperScreensaver>();
    // Start after the route has built, since prepare can notify other listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(source.prepare());
    });
    _rotation = Timer.periodic(Duration(minutes: widget.minutes.clamp(1, 1440)),
        (_) => unawaited(source.next()));
  }

  @override
  void dispose() {
    _rotation.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = context.select<UhdPaperScreensaver, ImageProvider?>((source) => source.image);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, if (current != null) current],
      ),
      child: image == null
          ? const SizedBox.expand()
          : Image(
              key: ObjectKey(image),
              image: image,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.expand(),
            ),
    );
  }
}

class _SaverSlideshow extends StatefulWidget {
  const _SaverSlideshow({
    super.key,
    required this.seconds,
    this.fit = BoxFit.cover,
    this.onPhoto,
    this.tint,
  });

  final int seconds;
  final BoxFit fit;
  final ValueChanged<ImageProvider>? onPhoto;
  final Color? tint;

  @override
  State<_SaverSlideshow> createState() => _SaverSlideshowState();
}

class _SaverSlideshowState extends State<_SaverSlideshow> {
  late final Future<List<String>> _photos = screensaverPhotoPaths();
  Timer? _timer;
  int _frame = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(_SaverSlideshow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seconds != widget.seconds) _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: widget.seconds), (_) => next());
  }

  void next() => setState(() => _frame++);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
    future: _photos,
    builder: (context, snapshot) {
      final files = snapshot.data;
      if (files == null || files.isEmpty) return const SizedBox.expand();
      final path = files[_frame % files.length];
      final image = FileImage(File(path));
      widget.onPhoto?.call(image);
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        child: SizedBox.expand(
          key: ValueKey(path),
          child: Image(
            image: image,
            fit: widget.fit,
            color: widget.tint,
            colorBlendMode: BlendMode.srcATop,
            errorBuilder: (_, _, _) => const SizedBox.expand(),
          ),
        ),
      );
    },
  );
}
