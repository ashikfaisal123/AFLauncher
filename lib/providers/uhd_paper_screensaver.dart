import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

import 'settings_service.dart';
import 'uhd_paper_feed.dart';

class UhdPaperScreensaver extends ChangeNotifier {
  UhdPaperScreensaver(this._settings);

  final SettingsService _settings;
  final _feed = UhdPaperFeed();
  Future<File> _cache(UhdPaperPeople people) => getApplicationSupportDirectory().then(
      (directory) => File('${directory.path}/arc_saver_uhdpaper.${UhdPaperFeed.cacheVersion}.${people.name}'));
  UhdPaperPeople get _people => _settings.uhdPaperPeople(screensaver: true);
  Object? _imageOptions;
  ImageProvider? _image;
  UhdPaperPeople? _imagePeople;
  ImageProvider? get image => _imagePeople == _people ? _image : null;
  bool busy = false;
  bool _disposed = false;

  Future<void> prepare() async {
    if (_disposed || busy) return;
    try {
      final people = _people;
      final file = await _cache(people);
      if (_disposed || busy || people != _people) return;
      if (image == null && await file.exists()) {
        final bytes = await file.readAsBytes();
        if (_disposed || busy || people != _people) return;
        _image = ResizeImage(MemoryImage(bytes), width: 3840, allowUpscaling: false);
        _imagePeople = people;
        notifyListeners();
      }
      final settings = _settings.uhdPaperOptions(screensaver: true);
      final options = (settings.label, settings.topics, settings.quality, settings.shuffle, people);
      if (image == null || _imageOptions != options ||
          DateTime.now().difference(await file.lastModified()) >= Duration(minutes: settings.interval)) {
        await next();
      }
    } on FileSystemException {
      if (!_disposed) await next();
    }
  }

  Future<bool> next() async {
    if (_disposed || busy) return false;
    busy = true;
    notifyListeners();
    File? pending;
    try {
      final settings = _settings.uhdPaperOptions(screensaver: true);
      final people = _people;
      final options = (settings.label, settings.topics, settings.quality, settings.shuffle, people);
      final result = await _feed.next(
        label: settings.label,
        queries: UhdPaperFeed.parseTopics(settings.topics),
        quality: settings.quality,
        shuffle: settings.shuffle,
        people: people,
      );
      if (result == null || _disposed) return false;
      final buffer = await ui.ImmutableBuffer.fromUint8List(result.bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        descriptor.dispose();
      } finally {
        buffer.dispose();
      }
      final file = await _cache(people);
      final staged = pending = File('${file.path}.pending');
      await staged.writeAsBytes(result.bytes, flush: true);
      final current = _settings.uhdPaperOptions(screensaver: true);
      if (_disposed || options != (current.label, current.topics, current.quality, current.shuffle, _people)) return false;
      staged.renameSync(file.path);
      _feed.markDisplayed(result.post);
      _imageOptions = options;
      final previous = _image;
      _image = ResizeImage(MemoryImage(result.bytes), width: 3840, allowUpscaling: false);
      _imagePeople = people;
      if (previous != null) await previous.evict();
      return true;
    } catch (_) {
      // Keep the previous screensaver image if the feed or disk is unavailable.
      return false;
    } finally {
      try {
        if (pending != null && pending.existsSync()) pending.deleteSync();
      } on FileSystemException {
        // A remaining temporary file can be overwritten on the next refresh.
      }
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
