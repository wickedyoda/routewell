# Use AdGuard Home

Routewell controls the AdGuard Home instance running on your GL.iNet router. AdGuard Home must be enabled on the router first. If it is off, Routewell shows that state and the settings have no effect until you turn it on in the router's admin panel.

## Connect Routewell to AdGuard Home

Open **Settings › Router › AdGuard config**.

- **Credentials:** choose **Router password** to reuse the router admin login, or **Separate account** and enter an AdGuard Home username and password. On firmware 4.9 and later, the router password may stop working for AdGuard Home; create an AdGuard Home account and switch to **Separate account**.
- **Port:** AdGuard Home's web port, normally `3000` on the router.
- **Use HTTPS:** turn on if AdGuard Home serves HTTPS on the router. It is off by default; when off, AdGuard credentials travel over plain HTTP on your local network.

Click **Test Connection** to check the router, AdGuard Home, and SSH. AdGuard passwords are saved in the macOS Keychain.

## Overview

Open **AdGuard Home**. The Overview shows protection status, query/blocked counts, a 24-hour activity chart, and top blocked domains, queried domains, and devices.

- **Turn Off Protection** disables filtering; **Turn On** / **Resume** enables it.
- Choose an activity range from the picker.
- Click **Refresh** to update immediately.

## Filters

Open the **Filters** tab:

- **Blocklists** and **Allowlists**: see subscribed lists, toggle them on or off, and add a list from a URL or a local file.
- **Custom rules**: add or edit filtering rules, then click **Save**. **Revert** discards edits. The sheet includes a rule syntax reference.
- The check interval controls how often AdGuard Home updates its lists.

## DNS settings

Open the **DNS** tab:

- **Upstream servers:** view configured upstream DNS servers, their response times, and query routing mode; add or edit a list with **Edit…** / **Add**.
- **Blocking:** choose how blocked requests are answered (for example default IP or NXDOMAIN) and set IPv4/IPv6 answers.
- **Cache:** set the DNS cache size.
- **Security and privacy:** configure AdGuard Home's DNS security/privacy options.
- Click **Apply** to save or **Revert** to reload from the router.

## Query Log

Open the **Query Log** tab to read every DNS request live.

- Search by domain; filter by status (processed, blocked, etc.) and clear filters with **Clear**.
- Select a row to open its inspector: the device, domain, query type, time, status, reason, and response.
- Use **Show Only This Client** to filter to that device.
- **Block** or **Unblock** a domain directly from the inspector.
- Click **Load More** to page through older entries.

## Instance

Open the **Instance** tab to manage the AdGuard Home service.

- **Restart**, **Stop…**, or turn AdGuard Home off; turning it off returns devices to the router's normal DNS.
- **Backups:** click **Back Up Now** to save AdGuard Home's settings on this Mac. Backups can be **Export…**ed to a file or **Restore…**d (restore asks for confirmation). Backups and restores require SSH; see [Set up SSH](Set-up-SSH.md).
- **Data retention:** choose how long query and statistics data is kept.
- **Clear** removes stored query/stats data after confirmation.

> **Privacy note:** the Query Log contains the domains your devices request. Treat exported logs and backups as private data.
