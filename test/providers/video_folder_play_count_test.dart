import 'package:arclauncher/providers/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('video folders retain their previous defaults and save counts separately', () async {
    SharedPreferences.setMockInitialValues({'video_folder_home_seconds': 900});
    final preferences = await SharedPreferences.getInstance();
    final settings = SettingsService(preferences);
    expect(settings.videoFolderPlayCount(false), 0);
    expect(settings.videoFolderPlayCount(true), 20);

    for (final count in [10, 30, 50, 100]) {
      await settings.setVideoFolderPlayCount(true, count);
      expect(SettingsService(preferences).videoFolderPlayCount(true), count);
      expect(settings.videoFolderPlayCount(false), 0);
    }
    await settings.setVideoFolderPlayCount(false, 30);
    await settings.setVideoFolderPlayCount(true, 0);
    expect(settings.videoFolderPlayCount(false), 30);
    expect(settings.videoFolderPlayCount(true), 100);
    await settings.setVideoFolderPlayCount(false, 0);
    expect(settings.videoFolderPlayCount(false), 0);
    expect(settings.videoFolderOptions(false).seconds, 900);
  });
}
