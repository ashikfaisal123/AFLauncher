# AFLauncher branding and migration

**Display name:** AFLauncher  
**Expansion:** Alternate Future Launcher  
**Primary identity:** orange → amber → pink → violet neon portal with an angular AF monogram.  
**Status:** approved neon artwork synchronized across repository and Android source; signed APK build and live-device validation pending.

## Compatibility guarantees

- Preserve the shipped application ID `local.minipc.arc`. Changing it would install a different app rather than upgrading the existing one.
- Preserve the existing signing certificate and increase Android version code for the next release.
- Preserve established Java/Dart class names, stored preferences, widget IDs, method channels, and service authorities unless a deliberate migration is implemented.
- The GitHub repository has been renamed to `ashikfaisal123/AFLauncher`. Both updater and release publisher target the new canonical URL. Legacy GitHub redirects can still serve older links, but new builds use the renamed endpoint.
- Keep upstream Arc Launcher, LTvLauncher, and FLauncher credits and GPL notices intact.
- The selected original neon AF monogram is the single visual source of truth. Its resized PNGs are used by Android and the About screen; GitHub uses optimized versions of the same selected image. Historic screenshots remain archived.

## Assets

- `docs/images/aflauncher-logo.webp` — selected glossy AF icon displayed in the README.
- `docs/images/aflauncher-uploaded-hero.png` — uploaded GitHub hero artwork.
- `docs/images/aflauncher-banner.webp` — matching neon portal TV artwork.
- `docs/images/aflauncher-social-preview.jpg` — 1280 × 640 repository social-preview upload source (GitHub Settings > General > Social preview).
- `assets/icon.png` — selected AF icon used in the About screen.
- `assets/banner.png` — matching TV banner.
- `android/app/src/main/res/drawable-nodpi/aflauncher_icon.png` — Android native launcher icon.
- `android/app/src/main/res/drawable-nodpi/aflauncher_tv_banner.png` — Android TV banner.
- `android/app/src/main/res/mipmap-*/ic_launcher.png` — density-specific icon variants.
- `android/app/src/main/res/drawable-*/ic_launcher_foreground.png` — safe-area adaptive foreground variants.

## Before publishing

Build and smoke-test `github` release for x86_64, confirm the icon and TV banner in Android TV Home, verify About, updater, support/feedback URLs, and in-place update against a signed pre-rebrand APK. Keep exact source commit, UTC build timestamp, version code, signer certificate fingerprint, and SHA-256 in release notes. Do not claim a signed release has been built until verified.

## Historic GitHub releases

A completed one-time GitHub Actions workflow updated historical release titles and display descriptions from Arc Launcher to AFLauncher. It deliberately preserves release tags and the filenames of already-published signed APKs, because changing their download URLs could break bookmarks and existing update installations. Newly signed APKs will use the `aflauncher-v...` filename via `tools/publish-aflauncher-updater-release.ps1`.
