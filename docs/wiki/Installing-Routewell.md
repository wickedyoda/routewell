# Install or upgrade Routewell

Routewell requires **macOS 26 or later**. Builds are ad-hoc signed, not notarized by Apple, so the first launch needs one permission step.

## Install from a release

1. Open the [Releases page](https://github.com/wickedyoda/routewell/releases) and download the latest `.dmg`.
2. Open the disk image.
3. Double-click **Install Routewell.command**. It copies Routewell to `/Applications`, clears the download quarantine flag, and opens the app.

If macOS will not run the command, open Terminal and run:

```sh
bash "/Volumes/Routewell/Install Routewell.command"
```

Or drag `Routewell.app` to Applications yourself, then clear the flag manually:

```sh
xattr -dr com.apple.quarantine /Applications/Routewell.app
```

Without that line, use **System Settings › Privacy & Security › Open Anyway**.

## Verify the download (optional)

The release page provides a `.sha256` file for both the `.dmg` and `.zip`. From the folder where you downloaded them:

```sh
shasum -a 256 -c Routewell-<version>-<build>-<sha>.dmg.sha256
```

## Upgrade

1. Quit Routewell.
2. Download and open the newer `.dmg`.
3. Run **Install Routewell.command** again.

The newer app replaces `/Applications/Routewell.app`. Router profiles, settings, and Keychain items stay in place. Check the [changelog](../../CHANGELOG.md) for what changed.

## First launch

- macOS asks whether Routewell may find devices on your local network. Choose **Allow**; without it the app cannot reach the router.
- If Gatekeeper still blocks the app, open **System Settings › Privacy & Security**, find the Routewell message, and choose **Open Anyway**.
- On first launch, the setup assistant opens. See [Connect a router](Connect-a-Router.md).

## Build a fresh app zip without a release

Repository maintainers can run **Actions → Install file → Run workflow**. The workflow builds a Release app and uploads the `.zip` and `.sha256` as run artifacts; if you supply a tag it also attaches them to that release. See [docs/checks.md](../../docs/checks.md) for inputs and details.

## Build from source

Xcode 27 and macOS 26 are required. See [Building Routewell](../../docs/building.md).
