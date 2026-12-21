# Export diagnostic logs

Routewell can save its current session log as a zip for troubleshooting. Logs are session-only and do not include router or device addresses, credentials, device names, or hardware information unless you explicitly include them.

## Export logs

1. Open **Settings › Advanced**.
2. Optionally turn on **Include identifying details (encrypted)**.
3. Click **Collect & Export Logs…**.
4. Choose where to save the zip and click **Save**.

The suggested file name is `Routewell-Logs-YYYY-MM-DD-HHMM.zip` using local time. A success message shows the saved file name.

## What is in the zip

- `README.txt` explains the archive.
- `app-info.txt` contains only the app name, version, build, and macOS version.
- `session-log.json` contains this session's log events. Addresses, MAC addresses, emails, and sensitive fields are scrubbed.
- `system-details.sealed.json` appears only when **Include identifying details (encrypted)** is on. It adds this Mac's name and user, architecture, chip/hardware details, and the selected router's name and address.

## Encrypted identifying details

The identifying-details file is encrypted **per export**:

- A fresh ephemeral X25519 key is generated for every export.
- A one-time key is derived with HKDF-SHA256 from the ephemeral key and Routewell's diagnostics public key.
- The file is sealed with ChaChaPoly (AEAD).

Only the holder of the diagnostics private key can decrypt it. The private key is not in the repository or in the app; the app embeds only the public key. A decrypt helper and key live in the maintainer's vault.

An export with the toggle off is safe to share for most troubleshooting. If you turn the toggle on, treat the zip as private until the sealed file is decrypted.

## Note on log volume

The session log keeps a limited recent window (about 200 events). Frequent refresh cycles can fill it with successful RPC summaries; exporting soon after a problem occurs preserves the useful events. Logs are cleared between sessions.
