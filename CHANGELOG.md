# Changelog

All notable changes to this fork are recorded here. Entries follow
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and use the release
tags from this repository. Releases before `v0.20.6.beta` belong to the
[upstream project](https://github.com/simonsolts/routewell/releases).

## [Unreleased]

## [0.21.1] - 2026-12-21

### Changed

- New build line 0.21.1 (build 22) from a full review of the app.
- Network › Overview and Network › Quality now request the SSH port and DHCP reads on their own, so those rows populate without visiting the Ports and DHCP tabs first.
- README copy now reflects the completed Network screen and multiple-router support; the fork note and download link no longer describe the Network screen as unfinished.
- SECURITY.md now points at this fork's private vulnerability reporting and states the project is used at your own risk.
- Stabilized the AdGuard filters rules-editor test wait so the save-completion check does not race the controller state.

## [0.20.15.beta] - 2026-12-21

### Added

- Network › Overview now shows connection, client, AdGuard Home, Ethernet port, and DHCP lease summaries instead of the "Overview is next" placeholder.
- Network › DHCP lists active leases from `/tmp/dhcp.leases` over SSH — IP address, hostname, MAC address, and lease expiry. ([#20](https://github.com/wickedyoda/routewell/pull/20))
- Network › Map shows the WAN/router, enabled Wi-Fi networks, and connected clients.
- Network › Health surfaces the session health checks with freshness and failure details.
- Network › Quality summarizes gateway latency, Ethernet errors/drops, Wi-Fi signal, per-band client counts, and DHCP lease expiry.
- Multiple router profiles: the sidebar footer is now a router menu for switching profiles and choosing **Add Router…** to set up another router without removing the first. Each profile keeps its own credentials, certificate pin, SSH settings, and AdGuard config.

### Changed

- All seven Network segments are now available: Overview, Map, Wi-Fi, DHCP, Ports, Health, and Quality.

## [0.20.14.beta] - 2026-12-21

### Changed

- The SSH key file path and security-scoped bookmark now live in an encrypted Keychain item instead of `profiles.json`; existing profiles migrate automatically. Router and AdGuard Home credentials remain Keychain-only. ([#16](https://github.com/wickedyoda/routewell/pull/16))

## [0.20.13.beta] - 2026-12-21

### Fixed

- The Wi-Fi air map draws the channel block when a radio's width is `Auto` instead of leaving the band blank. ([#15](https://github.com/wickedyoda/routewell/pull/15))

## [0.20.12.beta] - 2026-12-21

### Added

- Network screen with live Wi-Fi and Ports segments; the remaining segments show an "is next" state. ([#14](https://github.com/wickedyoda/routewell/pull/14))

## [0.20.11.beta] - 2026-12-21

### Added

- Settings › Advanced › Collect & Export Logs… saves a redacted diagnostics zip (`README.txt`, `app-info.txt`, `session-log.json`).
- Optional "Include identifying details (encrypted)" adds `system-details.sealed.json`, sealed to the diagnostics X25519 key with a fresh ephemeral key per export.

### Changed

- Diagnostic logs and `app-info.txt` omit router/device addresses, credentials, device names, emails, MAC addresses, hostnames, and hardware identifiers. ([#13](https://github.com/wickedyoda/routewell/pull/13))

## [0.20.10.beta] - 2026-12-21

### Added

- Releases ship a `.dmg` containing `Routewell.app`, an Applications link, `Install Routewell.command`, and `Read Me.txt`; the helper copies the app to `/Applications`, clears the quarantine flag, and opens it. ([#12](https://github.com/wickedyoda/routewell/pull/12))

## [0.20.9.beta] - 2026-12-21

### Fixed

- Ad-hoc signed builds fall back to the login keychain when the data-protection keychain returns `errSecMissingEntitlement`, fixing "Keychain access was denied" during setup. ([#11](https://github.com/wickedyoda/routewell/pull/11))

## [0.20.8.beta] - 2026-12-20

### Added

- Manual **Install file** workflow that builds a fresh app zip and can attach it to a release, plus README install instructions for this fork. ([#8](https://github.com/wickedyoda/routewell/pull/8), [#9](https://github.com/wickedyoda/routewell/pull/9))

### Changed

- Version 0.20.8, build 14. ([#10](https://github.com/wickedyoda/routewell/pull/10))
- Removed the CodeQL workflow (its Swift tracer cannot run on these runners); CI checks documentation links in its place. ([#10](https://github.com/wickedyoda/routewell/pull/10))

## [0.20.7.beta] - 2026-12-14

### Added

- Export the session log as a zip from Settings. ([#5](https://github.com/wickedyoda/routewell/pull/5))

### Fixed

- Release the router login session with logout after the two-challenge sign-in, preventing the router's five-session table from leaking and returning `-32000` with the correct password. ([#5](https://github.com/wickedyoda/routewell/pull/5))

## [0.20.6.beta] - 2026-12-14

### Added

- Router SSH port can be chosen during setup and in Settings. ([#2](https://github.com/wickedyoda/routewell/pull/2))
- CI builds the app zip after all checks and tests pass, and beta tags publish as GitHub pre-releases. ([#3](https://github.com/wickedyoda/routewell/pull/3), [#4](https://github.com/wickedyoda/routewell/pull/4))

### Changed

- Builds are gated by quality and security checks: Swift format lint on changed files, actionlint, gitleaks history scan, OSV dependency scan, plist/entitlements validation, documentation links, and Xcode project validation. ([#2](https://github.com/wickedyoda/routewell/pull/2))

[0.20.15.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.15.beta
[0.20.14.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.14.beta
[0.20.13.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.13.beta
[0.20.12.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.12.beta
[0.20.11.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.11.beta
[0.20.10.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.10.beta
[0.20.9.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.9.beta
[0.20.8.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.8.beta
[0.20.7.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.7.beta
[0.20.6.beta]: https://github.com/wickedyoda/routewell/releases/tag/v0.20.6.beta
