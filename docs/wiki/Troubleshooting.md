# Troubleshooting

## The app will not open

The build is ad-hoc signed and not notarized. Open the `.dmg` and run **Install Routewell.command**; it clears the download quarantine flag. If macOS blocks the command, run it from Terminal:

```sh
bash "/Volumes/Routewell/Install Routewell.command"
```

Or clear the flag after copying to Applications:

```sh
xattr -dr com.apple.quarantine /Applications/Routewell.app
```

Then open Routewell, or choose **System Settings › Privacy & Security › Open Anyway**.

## Setup cannot find the router

- Make sure the Mac is on the router's network (not a different VLAN, guest network, or VPN).
- Allow Local Network access: **System Settings › Privacy & Security › Local Network → Routewell** on, then click **Try Again**.
- Click **Enter Address Manually…** and enter the router's IP or host name. For a non-standard HTTPS port, use `host:port`, for example `10.0.84.1:7443`. Routewell always uses HTTPS; do not enter `http://`.

## "Keychain access was denied" during sign-in

Update to **0.20.9 or later**. Ad-hoc signed builds have no keychain access group; from 0.20.9 Routewell falls back to the login keychain when the data-protection keychain returns `errSecMissingEntitlement`.

## The router rejects the correct password

Update to **0.20.7 or later**. Earlier builds leaked router login sessions until the router's five-session table filled and returned access denied (`-32000`). From 0.20.7, Routewell logs out after the two-challenge sign-in. If the router has paused sign-in after repeated attempts, wait about a minute and try again.

## Certificate warning

Routewell remembers the router certificate. If the certificate changes, check that you expected a router reset or firmware reinstall. If not, do not trust the new certificate. To remove a stale trust, open **Settings › Router › HTTPS certificate → Forget…** and connect again.

## SSH is not responding or the key is rejected

- Confirm SSH is enabled in the router's admin panel and that **Settings › Router › SSH → Port** matches the router (most use `22`; some use `122`).
- Confirm the **public** half of your key is in the router's authorized keys and that you selected the **private** key file.
- Passphrase-protected keys are not supported; use a key without a passphrase.
- If you moved the key file, click **Choose…** and select it again.
- If the host key changed unexpectedly, do not trust it; if you changed routers or reinstalled firmware, use **Forget…** under **Host key** and trust the new fingerprint.

## AdGuard Home is empty or unreachable

- Turn on AdGuard Home in the router's admin panel.
- Open **Settings › Router › AdGuard config** and click **Test Connection**.
- On firmware 4.9 or later, the router password may not work for AdGuard Home. Create a separate AdGuard Home account and choose **Separate account**.
- Check the AdGuard port (usually `3000`) and the **Use HTTPS** toggle.
- AdGuard Home credentials are sent over HTTP when **Use HTTPS** is off; use HTTPS if your router supports it.

## Wi-Fi changes fail or a band is missing

- Radio changes restart the band and disconnect clients; expect a brief outage. Use a wired connection if possible.
- If a screen says SSH is required, enable SSH in **Settings › Router** and click **Check Again**.
- The 2.4 GHz graph and Auto-width band display were fixed in **0.20.13**; update if a band is blank.
- If a Wi-Fi edit is rejected, open the review sheet and confirm the router accepted the change; the app shows the failure reason.

## Where are my settings stored?

Routewell is sandboxed. Profiles and preferences live in its Application Support container. Passwords and the SSH key file reference live in macOS Keychain. Routewell does not copy your private key.

## Still stuck?

Collect logs from **Settings › Advanced › Collect & Export Logs…**; see [Export diagnostic logs](Export-Diagnostic-Logs.md). Include the app version, macOS version, router model, and firmware version when reporting a problem. Do not post credentials or router addresses publicly.
