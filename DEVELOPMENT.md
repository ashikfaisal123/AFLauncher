# Building AFLauncher

Use Flutter 3.41.9, Android SDK 36 and JDK 21. Build the `github` release flavor for `android-x64` with a new version name (`2.1.43` for the UHD Paper defaults update) and a build number higher than the previously published signed APK. Inspect the previous APK's Android version code before assigning the new build number. The package is `local.minipc.arc`.

Supply `ARC_LOCAL_SIGNER` and `ARC_LOCAL_SIGNER_PASSWORD` through a private build environment. Android requires the same certificate for compatible in-place updates.

## In-app updates for the rooted Android TV build

Build the signed GitHub APK with `--dart-define=ENABLE_SELF_UPDATER=true`. Give each release a new version name and a higher Android version code. After pushing the matching source commit, run `tools/publish-aflauncher-updater-release.ps1` on the signing machine with the new APK, a previously verified, identically signed earlier APK, the Android SDK build-tools directory and the published source commit SHA. The script checks the package and signing certificate, uploads to a draft release, and publishes after the upload validates. Use Git Credential Manager on the build machine.

**About → Check for updates** downloads a matching newer Stable release. Android validates and installs the package after system approval.

Keep advancing the Android version code and use the `vX.Y.Z` Git tag for updater compatibility. The release publisher stamps the displayed build identifier and APK filename with the APK's UTC build time. Release notes record the version code, source commit, and SHA-256.

## Feedback form

Both About feedback entries display the bundled Anonymeter QR code. If the form address changes, regenerate the PNG with the new HTTPS URL and update the address shown below the code.

## Optional project support

About → Support AFLauncher opens the optional one-time Stripe payment link. If the checkout URL changes, update `ArcSupportDialog.paymentUrl` and regenerate the text-free QR at `assets/aflauncher-donation-qr.png` with a four-module white margin. The Android method channel opens only HTTPS links on `buy.stripe.com` in an external browser. The app does not collect payment information or require donations.

## AFLauncher branding

The user-facing name is AFLauncher (Alternate Future Launcher). Android's stable application ID (`local.minipc.arc`), signing certificate, and runtime method-channel names remain unchanged for installed-app compatibility. The release source is now `ashikfaisal123/AFLauncher`. The native Android launcher icon and TV banner use the user-approved neon artwork: `android/app/src/main/res/drawable-nodpi/aflauncher_icon.png` and `aflauncher_tv_banner.png`. Density-specific mipmap and adaptive foreground resources use the same icon, while the About dialog displays `assets/icon.png`. The README references `docs/images/aflauncher-logo.webp` and `aflauncher-banner.webp`. A matching `aflauncher-social-preview.jpg` is available for a manual upload through GitHub repository Settings. Do not regenerate these icon assets with the older `flutter_launcher_icons` preset or publish an APK with a different signing certificate. Existing archived screenshots and upstream license credits are retained.
