# Phone companion and media plugins

## Phone companion

Start with an opt-in web companion that the TV serves on the local network. This lets Android and iPhone users try it without installing another APK. Keep the server stopped until the user opens the pairing screen. Show an expiring pairing code and ask for confirmation on the TV before granting control. Revoking a pairing should invalidate the session immediately.

The first version should read and change a small set of launcher preferences, including wallpaper source, icon pack and screensaver settings. Keep network credentials, account settings, app installation, and root actions outside the companion API.

For media sharing, accept one selected photo or video at a time and stage it in a private temporary directory. Check file size and media type before previewing it. On the TV, give the user three choices: preview, set as Home wallpaper, or set as the screensaver. Reuse the existing wallpaper and screensaver import paths so decoder handling and persisted settings stay consistent. Discard canceled files and remove expired transfers.

Acceptance checks include pairing on both phone platforms, confirming that an unpaired browser cannot upload or change settings, previewing a photo and video, and verifying that a canceled transfer leaves the current background intact.

## Media plugins

AFLauncher 2.1.47 reads Android TV Watch Next. Its Plugins screen manages installed wallpaper providers. [Lounge](https://github.com/Gingerbreadfork/lounge/blob/main/docs/FEATURES.md) uses a different plugin interface: signed WebAssembly bundles with a pinned publisher key, limited storage, network access restricted by a manifest, and execution limits.

Add read-only media adapters before accepting third-party executable bundles. Start with one media server's resume list. Normalize it to a source ID, stable content ID, title, optional artwork and progress, and an app-specific playback action. Merge those records with Android TV Watch Next and apply the existing per-source selection. Keep each server's credentials in protected device storage.

Lounge bundle compatibility is a separate integration. It needs support for the Lounge package format, publisher verification, a sandbox that enforces the host API and resource limits, and an x86-64 Android build. Verify that a bad bundle is rejected and that a running plugin cannot access undeclared hosts, device files, or other plugins' settings before offering imports.
