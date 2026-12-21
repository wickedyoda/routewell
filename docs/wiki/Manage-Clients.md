# Manage clients

Open **Clients** in the sidebar to see every device the router reports.

## Read the client list

- The table lists each device with its name, MAC address, IP address, connection, Wi-Fi signal, and DNS query counts.
- Select a device to open its details pane.
- New devices that joined after Routewell first recorded the network appear in **New devices**; click **Review…** to open one.

## Inspect a device

In the details pane:

- **Overview:** connection, address, signal, vendor/name, and current status.
- **Presence:** an on/off timeline for the device, with range choices. **Clear History…** removes Routewell's locally stored presence history for this device.
- **DNS activity / Recent requests:** domains the device asked for and which requests AdGuard Home blocked. This uses the AdGuard Home query log, so AdGuard Home must be enabled and reachable.
- **Top domains:** the most requested domains for the device in the selected window.
- **Ping / Wake:** test whether the device responds or send a wake-on-LAN packet. These require **SSH**; see [Set up SSH](Set-up-SSH.md).
- **Copy Details:** copies a text summary to the clipboard.

## Name and annotate a device

In the device's profile section:

- Set a **Display name** and **Category**.
- Add **Private notes**.
- Mark it as a favourite.

These are stored on this Mac by MAC address. The router is not changed.

Click **Save Profile** to apply your edits, or **Clear Profile** to remove the display name, category, notes, favourite, and monitoring settings stored for the device on this Mac.

## Forget a device

At the bottom of the profile section, click **Forget Device…**. Routewell removes its saved presence history, notes, and preferences for that device from this Mac. It does not change router configuration.

## Private notes

Keep private notes free of passwords or recovery codes. They are stored locally in Routewell's Application Support folder, not in the router.
