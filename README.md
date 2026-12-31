# AFLauncher — Alternate Future Launcher

![AFLauncher — uploaded neon portal artwork](docs/images/aflauncher-uploaded-hero.png)

<p align="center"><img src="docs/images/aflauncher-logo.webp" alt="AFLauncher selected glossy orange, pink and violet AF portal icon" width="220" /></p>

**AFLauncher** (Alternate Future Launcher) is an independent Android TV edition by **Ashik Faisal**, based on [Arc Launcher 1.3.0](https://github.com/meddouribadis/arclauncher) and its upstream launcher projects.

This edition includes wallpaper rotation and live wallpapers, optional TV widgets and screensavers, original and themed app icons, Arc Icon Match, remote shortcuts, and display tools. Closing running apps requires an approved root grant. Other features follow the permissions and capabilities of the device.

[UHD Paper](https://www.uhdpaper.com/) is the primary online image source for Home wallpaper and Screensaver. Both sources can be changed independently in AFLauncher settings. The initial selection is applied once; subsequent choices are retained. Previously selected picture/video folders remain available.

- [Credits and upstream projects](CREDITS.md)
- [Bundled wallpaper photo credits](WALLPAPER-CREDITS.md)
- [Build and signing information](DEVELOPMENT.md)
- [AFLauncher branding and compatibility notes](BRANDING.md)
- [GPL license](LICENSE)

The stable Android application ID remains `local.minipc.arc` to preserve in-place upgrades, installed settings, launcher defaults, and the existing signing identity. This edition retains its separate signing identity and remains distinct from the upstream Google Play app.

**Selected official artwork:** the neon portal logo and matching banner above are the approved AFLauncher branding. Android launcher resources and the About screen now use the same icon. A GitHub [social-preview image](docs/images/aflauncher-social-preview.jpg) is also available for repository settings.

**Signed APK status:** Existing releases through `v2.1.44` were built before the AFLauncher source rebrand. Their release titles now say AFLauncher, but the installed app name and icon in those APKs may still use the previous branding. The replacement signed APK has not yet been built or verified.

## Screenshots

Screenshots below were captured on a Lenovo mini PC running the earlier launcher build at 1080p. Updated AFLauncher screenshots will be added after device validation.

[![Nine AFLauncher interface views showing settings, icon controls, wallpaper settings, widgets, app folders, Home, and the screensaver](docs/images/lenovo-gallery/feature-overview.jpg)](docs/images/lenovo-gallery/feature-overview.jpg)

### Wallpaper-first Home

![AFLauncher Home with a sunset wallpaper, a transparent weather forecast, and a bottom row of favorite apps](docs/images/lenovo-gallery/home.jpg)

Keep the wallpaper in view with a compact row of favorites. The optional weather widget shows the current conditions and forecast, and AFLauncher can tint its text and icons to suit the wallpaper.

| App folders | Home icon appearance |
| --- | --- |
| [![All Apps with the App Store folder open](docs/images/lenovo-gallery/app-folder.jpg)](docs/images/lenovo-gallery/app-folder.jpg) | [![Home icon appearance controls over the launcher wallpaper](docs/images/lenovo-gallery/home-icons.jpg)](docs/images/lenovo-gallery/home-icons.jpg) |
| Group related apps under one tile. The tile previews its contents and opens a compact panel. | Choose original or themed icons and adjust how they look together on Home. |
| **Widget picker** | **UHD Paper controls** |
| [![Widget picker with weather, clock, system monitor, music controls, and slideshow options](docs/images/lenovo-gallery/widget-picker.jpg)](docs/images/lenovo-gallery/widget-picker.jpg) | [![UHD Paper settings with themes, people filter, image quality, rotation interval, and shuffle](docs/images/lenovo-gallery/wallpaper-controls.jpg)](docs/images/lenovo-gallery/wallpaper-controls.jpg) |
| Add AFLauncher widgets or widgets supplied by installed apps. Hold OK on an AFLauncher widget to move it, or press OK twice for its options. | Choose themes, filter images with people, select the preferred resolution, and set the rotation and shuffle behavior. |

### Six icon packs

[![The same Lenovo app row with Original App Icons, Classic, Prism Glass Tiles, Prism Glass Lenses, Midnight OLED, and Xenon Neon](docs/images/lenovo-gallery/icon-pack-comparison.jpg)](docs/images/lenovo-gallery/icon-pack-comparison.jpg)

Go to **Settings → Home icons → Icon pack** and press OK to cycle through the six styles. Icon size and opacity can be adjusted from the same panel.

### Full-screen screensaver

![AFLauncher screensaver showing ocean waves with an understated clock and weather overlay](docs/images/lenovo-gallery/screensaver.jpg)

Give the screensaver its own wallpaper source and rotation interval, and arrange the clock and weather separately from Home.
