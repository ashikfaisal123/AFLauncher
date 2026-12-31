# Phone companion and media plugins

## Phone companion

Open **Settings → Phone sharing → Start phone sharing**, then enter the displayed address in your phone's browser. Use a trusted local network. The address uses HTTP and the phone and TV must be able to reach each other. Enter the two-minute code and approve the pairing on the TV. Leaving the screen stops the server and clears its session.

Phone sharing lets you send one photo or video at a time, up to 100 MB. Review it on the TV and choose **Set as wallpaper**, **Set as screensaver**, or **Discard**. Launcher preference controls are planned separately.

Acceptance checks include pairing on both phone platforms, confirming that an unpaired browser cannot upload or change settings, previewing a photo and video, and verifying that a canceled transfer leaves the current background intact.

## Media plugins

AFLauncher 2.1.47 reads Android TV Watch Next. Its Plugins screen manages installed wallpaper providers. [Lounge](https://github.com/Gingerbreadfork/lounge/blob/main/docs/FEATURES.md) uses a different plugin interface: signed WebAssembly bundles with a pinned publisher key, limited storage, network access restricted by a manifest, and execution limits.

Add read-only media adapters before accepting third-party executable bundles. Start with one media server's resume list. Normalize it to a source ID, stable content ID, title, optional artwork and progress, and an app-specific playback action. Merge those records with Android TV Watch Next and apply the existing per-source selection. Keep each server's credentials in protected device storage.

Lounge bundle compatibility is a separate integration. It needs support for the Lounge package format, publisher verification, a sandbox that enforces the host API and resource limits, and an x86-64 Android build. Verify that a bad bundle is rejected and that a running plugin cannot access undeclared hosts, device files, or other plugins' settings before offering imports.

The [Lounge bundle and ABI documentation](https://github.com/Gingerbreadfork/lounge/blob/main/PLUGINS.md#bundling-signing-and-updates) specifies signed `.lgp` archives, per-plugin publisher key pinning, asset digest validation, and a `lounge` import namespace. A first compatibility test should use an upstream example that exports `lg_refresh`, returns a small data-only row, and requests no host access. Network-backed media sources need a second set of tests covering host allowlists, redirects, secret separation, and enforcement of memory and execution limits.
