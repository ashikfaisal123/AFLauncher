# Building Arc Launcher 2.0

Use Flutter 3.41.9, Android SDK 36 and JDK 21. Build the `github` release flavor for `android-x64` with version name `2.0.0` and build number `4196`. The package is `local.minipc.arc`.

Supply `ARC_LOCAL_SIGNER` and `ARC_LOCAL_SIGNER_PASSWORD` through a private build environment. Android requires the same certificate for compatible in-place updates.

## In-app updates for the rooted Android TV build

Build the signed GitHub APK with `--dart-define=ENABLE_SELF_UPDATER=true`. Give each release a new version name and a higher Android version code. After pushing the matching source commit, run `tools/publish-arc-updater-release.ps1` on the signing machine with the new APK, a previously verified Arc APK, the Android SDK build-tools directory and the published source commit SHA. The script checks the package and signing certificate, uploads to a draft release, and publishes after the upload validates. Use Git Credential Manager on the build machine.

**About → Check for updates** downloads a matching newer Stable release. Android validates and installs the package after system approval.

## In-app GitHub feedback

Register a GitHub App, enable device flow, grant repository Issues read/write access, and install it only on `ashikfaisal123/arclauncher-2.0`. Build Arc with `--dart-define=ARC_FEEDBACK_GITHUB_CLIENT_ID=<public-client-id>`. The client ID is public. The app uses GitHub's device code flow and holds the user's access token in memory for the current Arc process.

To verify the full delivery path, enable GitHub email notifications for all activity on the repository using the recipient's account. Send a marked test from Arc while signed in as a different GitHub user, record the issue number returned by Arc, and check the recipient's inbox for the GitHub message.
