# Routewell for Windows

Routewell for Windows is the Windows counterpart to the macOS Routewell app. It is a native C#/.NET 9 WPF application for Windows 10 (version 2004 / build 19041 or later, x64) and Windows 11 x64. It is inspired by [RouterPilot](https://github.com/TCDemo777/RouterPilot); the macOS app and this Windows app share the Routewell name and design goals, but this is a separate codebase.

Current version: **1.0.0-beta**.

## What the first beta includes

- Guided connection to a GL.iNet router over **HTTPS** using an IP address or host name, with a non-standard port in the address (`host:port`, for example `10.0.84.1:7443`).
- Router certificate trust-on-first-use with SHA-256 fingerprint confirmation and a warning when a saved certificate changes. Trusted fingerprints are stored in `%LocalAppData%\Routewell\trust.json`.
- The GL.iNet two-challenge login, authenticated JSON-RPC calls, a one-time retry after an access-denied response, and logout to release the router's session slot.
- Router password stored with **Windows DPAPI** for the current user; no plain-text password is written to disk.
- **Overview** with router model, firmware, host name, internet state, uptime, memory, CPU temperature, load average, wired/wireless client counts, AdGuard Home state, and the Wi-Fi networks reported by the router.
- **Diagnostics** session log and zip export (no passwords or router addresses).
- Wi-Fi, Clients, AdGuard Home, and Network screens are placeholders for the next beta slices, matching the macOS app's incremental rollout.

## Build and run

Requirements: Windows 10 2004+ or Windows 11 x64, and the .NET 9 SDK. The app targets `net9.0-windows10.0.19041.0`.

```powershell
# Unit tests for the shared core
dotnet test windows\Routewell.Windows.Tests\Routewell.Windows.Tests.csproj -c Release

# Run from source
dotnet run --project windows\Routewell.Windows\Routewell.Windows.csproj -c Release

# Single-file, self-contained Routewell.exe
dotnet publish windows\Routewell.Windows\Routewell.Windows.csproj -c Release -r win-x64 `
  --self-contained true -p:PublishSingleFile=true `
  -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true
```

The publish command writes a single `Routewell.exe` to `windows\Routewell.Windows\bin\Release\net9.0-windows10.0.19041.0\win-x64\publish\`. The executable bundles the .NET runtime and the WPF/native libraries; no .NET install is needed on the target PC. It is not code-signed yet, so Windows SmartScreen may warn on first launch.

On Linux the projects can still be compiled and tested with `-r win-x64 -p:EnableWindowsTargeting=true`; CI runs the real build on `windows-latest`.

## Repository layout

- `Routewell.Windows.Core` — endpoint parsing, certificate trust store/evaluator, GL.iNet login hashing and RPC client, Overview parsing.
- `Routewell.Windows` — WPF app shell, setup/settings, Overview, Diagnostics export.
- `Routewell.Windows.Tests` — xUnit tests for core behaviour.

## Versioning and CI

`.github/workflows/windows.yml` runs the core tests and builds the app on every push to `windows-build`, uploads `Routewell-1.0.0-beta-win-x64.exe` with a SHA-256 sidecar as a workflow artifact, and attaches both to a pre-release for `windows-v*` tags. Versioning follows the macOS beta convention: `1.0.0-beta` with a `windows-v1.0.0.beta` pre-release tag.

## Security notes

- Passwords use Windows DPAPI (`DataProtectionScope.CurrentUser`); the settings file holds only the protected blob.
- HTTP redirects are disabled, TLS certificate validation is explicit, and changed router certificates require confirmation.
- Router RPC sessions release with `logout` on disconnect and window close.
- The session log contains only method-level events; it never logs passwords, session IDs, or router addresses.

## License

Routewell is licensed under the GNU General Public License v3.0 only, with the attribution term in the repository's [LICENSE](../LICENSE) and [NOTICE](../NOTICE). RouterPilot is a separate GPL-3.0-only project by Tristan; see the repository [README](../README.md) for attribution.
