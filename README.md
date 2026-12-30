<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/wickedyoda/routewell/main/images/routewell-header-light-text.png">
  <img src="https://raw.githubusercontent.com/wickedyoda/routewell/main/images/routewell-header-dark-text.png" alt="Routewell" width="380">
</picture>

# Routewell - for GL.iNet Routers

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-000000?logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white)
![Status: beta](https://img.shields.io/badge/status-beta-orange)
[![Release](https://img.shields.io/github/v/release/wickedyoda/routewell?include_prereleases&sort=semver)](https://github.com/wickedyoda/routewell/releases)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

</div>

Routewell shows you what your GL.iNet router is doing, in real time. See the health
of your network at a glance. Find every device on your network. Set up and tune
your Wi‑Fi, see every DNS request, and control AdGuard Home from your Mac.

Routewell talks directly to your router on your local network. It has no
account and no cloud service.

> **Fork note.** This is `wickedyoda`'s fork of
> [simonsolts/routewell](https://github.com/simonsolts/routewell). It adds CI
> quality and security gates before any build, beta releases built by GitHub
> Actions, an installer DMG, a fix for the router login-session leak (`-32000`
> access denied with the right password), a Keychain fallback fix for
> ad-hoc builds, the complete Network screen (Overview, Map, Wi‑Fi, DHCP, Ports,
> Health, and Quality), multiple-router profiles, and
> **Settings › Advanced › Collect & Export Logs…** for a redacted diagnostics
> archive with optional encrypted details. See [CHANGELOG.md](CHANGELOG.md).

<p align="center">
  <a href="https://github.com/wickedyoda/routewell/releases"><b>Download the latest build</b></a>
  · macOS 26 or later · tested on the GL.iNet Flint 4 with firmware 4.9.1
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/wickedyoda/routewell/main/images/overview.png" alt="The Routewell Overview screen, with router, internet, AdGuard Home, and client status" width="900">
</p>

## Features

### Setup and connections

- **Guided setup assistant.** Finds a GL.iNet router on your local network or
  accepts a manual HTTPS address, including a non-standard port such as
  `10.0.84.1:7443`. Confirms the router's certificate fingerprint and signs in
  with the router admin password.
- **Optional SSH.** Choose a custom SSH port and a key file your router already
  accepts. Routewell stores a Keychain reference to the key file and never
  copies the private key.
- **Credentials stay in the Keychain.** Router passwords, AdGuard Home
  passwords, and the SSH key reference are stored in the macOS Keychain;
  profiles hold references only.
- **Multiple routers.** The sidebar footer opens a router menu for switching
  profiles and choosing **Add Router…**. Each router keeps its own credentials,
  certificate pin, SSH settings, and AdGuard Home configuration.
- **Fork fixes.** Releases include the router login-session leak fix, the
  ad-hoc Keychain fallback, the 2.4 GHz Auto-width graph fix, and an installer
  disk image.

### Monitor and manage

- **Overview.** See the router, internet connection, AdGuard Home, and
  connected devices at a glance, along with load, memory, temperature, and
  uptime.
- **Router.** See performance, Multi-WAN, DNS, SQM, and firmware updates. With
  SSH on, see Ethernet ports, storage, system logs, DHCP reservations, and run
  network tests.
- **Network.** The Network screen now has live **Overview**, **Map**, **Wi‑Fi**,
  **DHCP**, **Ports**, **Health**, and **Quality** segments. Map shows the router,
  enabled Wi‑Fi networks, and connected clients; DHCP and Ports read over SSH;
  Health surfaces the session health checks; Quality summarizes latency,
  Ethernet errors, Wi‑Fi signals, band counts, and lease expiry.
- **Wi‑Fi.** An air map plots every Wi‑Fi device by band and signal strength
  and suggests improvements, such as a faster band or a separate IoT network.
  Edit names, passwords, security, and bands; set each radio's channel, width,
  and power; add guest, IoT, and Wi‑Fi 7 multi-link networks; share guest
  access with a QR code. Every change shows which radios restart and which
  devices must join again before you apply it.
- **Clients.** The Clients screen lists each device with its IP address,
  connection, Wi‑Fi signal, and DNS queries, and flags new devices. Inspect
  presence history, recent requests, and blocked requests; set a display name,
  category, notes, and favourite; ping or wake a device with SSH on.
- **AdGuard Home.** See queries, blocks, and the top blocked domains and
  devices. Turn protection on or off, or pause it. Manage blocklists,
  allowlists, custom rules, upstream DNS servers, cache, and security settings.
- **Query Log.** Read DNS requests live, search and filter by device or status,
  inspect a request, and block or unblock a domain from the inspector.
- **AdGuard Home instance.** Restart or stop AdGuard Home and set data
  retention. With SSH on, back up and restore its settings.
- **Menu bar.** Check router, internet, and AdGuard Home status without opening
  the main window.
- **Diagnostic logs.** Settings › Advanced › Collect & Export Logs… saves this
  session's log and app version as a zip. Logs carry no router or device
  addresses, credentials, device names, or hardware details; an optional
  identifying-details file is encrypted with a fresh key to the Routewell
  diagnostics key, so only its owner can read it.

<p align="center">
  <img src="https://raw.githubusercontent.com/wickedyoda/routewell/main/images/wifi-overview.png" alt="The Wi-Fi screen, with a map of Wi-Fi devices by band and signal, the networks, suggestions, and the three radios" width="900">
</p>

<table>
  <tr>
    <td width="50%"><img src="https://raw.githubusercontent.com/wickedyoda/routewell/main/images/wifi-iot-network.png" alt="The IoT network setup sheet, with name, password, bands, devices to move, and what the network can reach"></td>
    <td width="50%"><img src="https://raw.githubusercontent.com/wickedyoda/routewell/main/images/clients-screen.png" alt="The Clients screen with a device's overview in the details pane"></td>
  </tr>
  <tr>
    <td align="center"><sub>A separate network for smart home devices, with the access you choose</sub></td>
    <td align="center"><sub>Every device on your network, with signal and DNS counts</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="https://raw.githubusercontent.com/wickedyoda/routewell/main/images/adguard-overview.png" alt="The AdGuard Home screen, with protection status, a 24-hour activity chart, protection switches, and the top blocked domains, queried domains, and devices"></td>
    <td width="50%"><img src="https://raw.githubusercontent.com/wickedyoda/routewell/main/images/adguard-query-log.png" alt="The AdGuard Home Query Log, with one request open in the inspector"></td>
  </tr>
  <tr>
    <td align="center"><sub>AdGuard Home activity, protection, and top domains</sub></td>
    <td align="center"><sub>Every DNS request, live, with the reason it was blocked or allowed</sub></td>
  </tr>
</table>

## How-to guides

Step-by-step guides live in [`docs/wiki`](docs/wiki/Home.md):

- [Install or upgrade Routewell](docs/wiki/Installing-Routewell.md)
- [Connect a router](docs/wiki/Connect-a-Router.md)
- [Set up SSH](docs/wiki/Set-up-SSH.md)
- [Manage Wi‑Fi](docs/wiki/Manage-Wi-Fi.md)
- [Manage clients](docs/wiki/Manage-Clients.md)
- [Use AdGuard Home](docs/wiki/Use-AdGuard-Home.md)
- [Use the Network screen](docs/wiki/Use-the-Network-screen.md)
- [Export diagnostic logs](docs/wiki/Export-Diagnostic-Logs.md)
- [Troubleshooting](docs/wiki/Troubleshooting.md)

These pages are the source for the repository's GitHub Wiki how-to pages.

## Built with care

- **Native.** Routewell is a SwiftUI app for macOS 26. It looks and works like
  the other apps on your Mac, in light and dark mode.
- **Private.** Routewell talks only to your router, on your own network. It has
  no account, no cloud service, and no tracking. 
- **Secure.** Your router password stays in the macOS Keychain, and the app
  runs in the macOS sandbox. Optional SSH access uses your keys but never sees them.

## Coming next

Next on the list: maintenance tasks, notifications, analytics, VPN, and
applications.

## Get Routewell

> [!WARNING]
> **Routewell is in beta.** Some screens are not finished, and you can find
> bugs. It has been tested on one router only: the GL.iNet Flint 4
> (GL-BE14000) with firmware 4.9.1. Do not rely on it to manage a network that
> other people depend on.

Download the latest build from the
[Releases page](https://github.com/wickedyoda/routewell/releases) — take the
`.dmg` (a `.zip` is there too). This fork's builds are ad-hoc signed, not
notarized by Apple, so the first launch needs one permission step:

1. Open the disk image and double-click **Install Routewell.command**. It
   copies Routewell to Applications, clears the download flag, and opens it.
2. Or drag Routewell to Applications, then run
   `xattr -dr com.apple.quarantine /Applications/Routewell.app` in Terminal
   (without it, use System Settings › Privacy & Security › Open Anyway).

Routewell needs macOS 26 or later.

When you open Routewell for the first time, a setup assistant finds your
router. Sign in with your router's admin password; for a router on a
non-standard HTTPS port, enter the address as `host:port` (for example
`10.0.84.1:7443`). AdGuard Home and SSH are optional, and you can set up SSH
later. See [Connect a router](docs/wiki/Connect-a-Router.md) for the full
walkthrough.

To build Routewell from source, see [Building Routewell](docs/building.md).
Release history is in [CHANGELOG.md](CHANGELOG.md).

For a fresh build without a release, run the **Install file** workflow from the
[Actions](https://github.com/wickedyoda/routewell/actions/workflows/install.yml)
tab (Actions → Install file → Run workflow). It zips a Release build and leaves
it on the run's artifacts; see [docs/checks.md](docs/checks.md) for its inputs.

---

#### Acknowledgements

Routewell is heavily inspired by
[RouterPilot](https://github.com/TCDemo777/RouterPilot), created by
[Tristan](https://github.com/TCDemo777) and its contributors.

#### Copyright

Copyright © 2026 Simon Solts. Routewell is licensed
under the GNU General Public License v3.0 only, with one additional term under
Section 7(b): you must keep the attribution to the author. See [LICENSE](LICENSE),
[NOTICE](NOTICE) and [COPYRIGHT](COPYRIGHT). Third-party contributions retain their respective
copyright notices; see [Third-party notices](THIRD_PARTY_NOTICES.md).


#### Disclaimer

Routewell is an independent, unofficial project. It is not
affiliated with, endorsed, sponsored, or supported by GL.iNet. GL.iNet and its
product names, logos, and trademarks belong to their respective owners. All
other trademarks are the property of their respective owners. Use Routewell at
your own risk. The software is provided "as is", without warranty of any kind.
To the extent permitted by applicable law, the authors and contributors are not
liable for any loss or damage arising from its use, including data loss, device
damage, or network disruption. See [LICENSE](LICENSE) for the full warranty
disclaimer and limitation of liability.
