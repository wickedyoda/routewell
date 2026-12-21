# Set up SSH

SSH is optional. With it on, Routewell can read router details the web API does not expose:

- Ping and wake devices
- Port status
- Storage
- Router system log
- DHCP reservations
- Network tests
- AdGuard Home backup and restore

## Before you start

On the router's admin panel:

1. Enable SSH (the router's **SSH** setting).
2. Add the **public** half of your SSH key to the router's authorized keys for the account Routewell uses (it signs in as `root`).
3. Note the SSH port. Most routers use `22`; some use a custom port such as `122`.

On your Mac:

- Have the **private** key file ready (the file without `.pub`).
- The key must **not** have a passphrase; Routewell does not support passphrase-protected keys.

## Enable SSH in Routewell

**During setup:** choose **Set Up SSH** on the SSH step.

**Later:** open **Settings › Router › SSH** and turn on **Use SSH**.

Then:

1. Set **SSH port** to the router's SSH port (for example `22` or `122`).
2. Click **Choose Key File…** (or **Choose…**) and select the private key. In the file picker, press **⇧⌘.** to show the hidden `.ssh` folder.
3. Click **Continue**.
4. On **Check the router's SSH fingerprint**, compare the host key fingerprint with the router and click **Trust and Continue**.
5. Routewell checks that it can sign in with the key; a green result finishes setup.

If the router rejects the key, confirm the matching public key is installed on the router and choose the private key, not the `.pub` file. If SSH is not responding, confirm SSH is enabled and that the port matches the router.

## What Routewell stores

- Routewell **never copies your private key**. It reads the file through a security-scoped bookmark granted by the file picker.
- From version 0.20.14, the key file path and bookmark live in an encrypted Keychain item, not in `profiles.json`. Existing profiles migrate automatically.
- Routewell keeps its own SSH `known_hosts` for trusted router host keys. **Forget…** under **Settings › Router › Host key** removes a host key so the next connection asks again.
- Router and AdGuard passwords remain in the macOS Keychain.

## Turn SSH off or change settings

In **Settings › Router › SSH**:

- Turn off **Use SSH** to stop SSH features; the saved key reference remains until you change it.
- Change the port or click **Choose…** to pick another key; you may be asked to confirm the host key again.
- If you move or delete the key file, choose it again.

Some Wi-Fi operations that need OS-level access (for example roaming, DFS, or radar checks) also ask for SSH. If a screen says SSH is required, turn it on here and click **Check Again**.
