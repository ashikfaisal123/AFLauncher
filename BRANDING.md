# AFLauncher branding and migration

**Display name:** AFLauncher  
**Expansion:** Alternate Future Launcher  
**Primary identity:** orange → amber → pink → violet neon portal with an angular AF monogram.  
**Status:** rebrand source assets and visible labels; APK build/signing/device validation pending.

## Compatibility guarantees

- Preserve the shipped application ID `local.minipc.arc`. Changing it would install a different app rather than upgrading the existing one.
- Preserve the existing signing certificate and increase Android version code for the next release.
- Preserve established Java/Dart class names, stored preferences, widget IDs, method channels, and service authorities unless a deliberate migration is implemented.
- The GitHub repository has been renamed to `ashikfaisal123/AFLauncher`. Both updater and release publisher target the new canonical URL. Legacy GitHub redirects can still serve older links, but new builds use the renamed endpoint.
- Keep upstream Arc Launcher, LTvLauncher, and FLauncher credits and GPL notices intact.
- The historic screenshots and old binary icon assets remain for archival purposes; the manifest now points at AFLauncher vector drawables and the About page uses the AFLauncher logo painter.

## Assets

- `docs/images/aflauncher-logo.svg` — GitHub logo.
- `docs/images/aflauncher-banner.svg` — GitHub hero banner.
- `android/app/src/main/res/drawable/aflauncher_icon.xml` — native app icon.
- `android/app/src/main/res/drawable/aflauncher_tv_banner.xml` — Android TV banner.
- `lib/widgets/aflauncher_logo.dart` — in-app About icon.

## Before publishing

Build and smoke-test `github` release for x86_64, confirm the icon and TV banner in Android TV Home, verify About, updater, support/feedback URLs, and in-place update against a signed pre-rebrand APK. Keep exact source commit, UTC build timestamp, version code, signer certificate fingerprint, and SHA-256 in release notes. Do not claim a signed release has been built until verified.

## Historic GitHub releases

A completed one-time GitHub Actions workflow updated historical release titles and display descriptions from Arc Launcher to AFLauncher. It deliberately preserves release tags and the filenames of already-published signed APKs, because changing their download URLs could break bookmarks and existing update installations. Newly signed APKs will use the `aflauncher-v...` filename via `tools/publish-aflauncher-updater-release.ps1`.
