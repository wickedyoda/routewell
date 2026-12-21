# Connect a router

The setup assistant connects Routewell to one GL.iNet router. You need the router's admin password and the Mac must be on the router's network (LAN or Wi-Fi).

## Set up a new router

1. Open Routewell. On **Welcome to Routewell**, click **Find My Router**.
2. If macOS asks for **Local Network** access, choose **Allow**.
3. Routewell searches the local network for a GL.iNet router and shows it on **Found your router**. Click **Continue**.
4. Give the router a name and click **Continue**.
5. On **Is this your router?**, compare the certificate fingerprint with the router and click **Trust Certificate**. Routewell remembers this certificate and warns you if it changes.
6. Enter the router's admin password and click **Sign In**. The password is saved in the macOS Keychain.
7. On **Do more with SSH**, click **Set Up SSH** to configure it now, or **Not Now**. You can enable it later in Settings › Router.
8. Click **Open Routewell**.

Routewell checks whether AdGuard Home is enabled on the router while finishing setup. Its connection settings are in Settings › Router › AdGuard config.

## Add a router that was not found

If the search does not find the router, click **Enter Address Manually…** (or wait for **Couldn't find your router**).

1. Enter the router's IP address or host name. Routewell always uses **HTTPS**; leave the scheme out.
2. For a non-standard HTTPS port, append it to the address, for example `10.0.84.1:7443` or `192.168.8.1:7443`.
3. Click **Connect**, then continue with the name, certificate, and password steps above.

Common reasons the search misses a router:

- The Mac is on a different network or VLAN.
- Local Network permission is denied. Open **System Settings › Privacy & Security › Local Network** and turn on Routewell.
- The router listens on a non-standard HTTPS port. Use the manual address with the port.

## Certificate prompts

- **First connection:** the router's certificate is self-signed, so Routewell asks you to confirm its SHA-256 fingerprint before trusting it. Confirm it is your router before accepting.
- **Changed certificate:** if the certificate later changes, Routewell asks again. This happens after a router reset or firmware reinstall; if you did not expect it, do not trust it.
- **Forget a certificate:** open **Settings › Router › HTTPS certificate → Forget…** to remove the saved trust.

## Change the router later

Open **Settings › Router**:

- Edit the router's **Name** or **Address** (`host` or `host:port`).
- Click **Change…** to replace the saved router password.
- Click **Test Connection** to check the router, AdGuard Home, and SSH.
- Click **Start Setup Again…** to remove this router and all of its settings from Routewell and run setup from the beginning.

## Switch routers or add another router

Open the router menu at the bottom of the sidebar (click the router name). It lists every saved router with a checkmark on the active one, plus **Add Router…**.

- Choose a router to switch to it. Routewell opens a fresh session for that router; its own password, certificate pin, SSH key, host key, and AdGuard Home settings are used.
- Choose **Add Router…** to run the setup assistant for another router. The new router is added as a separate profile, and the existing routers stay saved.
- To remove a router, switch to it and use **Settings › Router › Start Setup Again…**. That removes only the selected router and its local settings.
