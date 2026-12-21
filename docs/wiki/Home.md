# Routewell Wiki

Routewell is an unofficial macOS app for **GL.iNet routers**. It shows router health, connected devices, Wi-Fi, and AdGuard Home from one window, and talks to the router directly on your local network. There is no account and no cloud service.

> Routewell is in beta and has been tested on the GL.iNet Flint 4 (GL-BE14000) with firmware 4.9.1. See the [README](../../README.md) for the feature list and the [changelog](../../CHANGELOG.md) for release history.

## How-to guides

- [Install or upgrade Routewell](Installing-Routewell.md)
- [Connect a router](Connect-a-Router.md)
- [Set up SSH](Set-up-SSH.md)
- [Manage Wi-Fi](Manage-Wi-Fi.md)
- [Manage clients](Manage-Clients.md)
- [Use AdGuard Home](Use-AdGuard-Home.md)
- [Use the Network screen](Use-the-Network-screen.md)
- [Export diagnostic logs](Export-Diagnostic-Logs.md)
- [Troubleshooting](Troubleshooting.md)

## Good to know

- **Multiple routers.** Open the router menu in the sidebar footer to switch profiles or choose **Add Router…**. Each profile keeps its own credentials, certificate pin, SSH settings, and AdGuard Home configuration.
- **Credentials stay in the Keychain.** Router and AdGuard passwords, and the SSH key file reference, are stored in macOS Keychain. Profile JSON contains references, not secrets.
- **Local network only.** macOS asks for Local Network permission on first launch. Routewell connects over HTTPS to the router and refuses unexpected redirects.
- **Beta software.** Do not rely on Routewell to manage a network other people depend on. See the disclaimer in the [README](../../README.md).
