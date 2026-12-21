# Manage Wi-Fi

Open **Wi-Fi** in the sidebar. The screen has three tabs: **Overview**, **Radios**, and **Multi-link**.

## Read the Wi-Fi overview

- **Air map:** every Wi-Fi device is plotted by band and signal strength. Hover a dot for details; devices that could use a faster band are highlighted.
- **Network cards:** each network shows its name, bands, and connected device count. Click a main network to edit it; click **Guest** or **IoT** to set up a separate network; click **Multi-link** to manage Wi-Fi 7 multi-link.
- **Suggestions:** Routewell lists possible improvements (faster band, multi-link, separate IoT network, DFS channels). Click the suggestion's action or dismiss it with **×**.
- **Radio tiles:** one tile per radio shows the current channel and mode. Click a tile (or open the **Radios** tab) to change radio settings.

## Edit a Wi-Fi network

1. Click a network card.
2. Change its name, password, security, visibility, bands, or other options shown in the sheet.
3. Click **Apply…** or **Review…**. Routewell shows which devices must reconnect and which radios restart.
4. Confirm the change.

If the change needs a reconnect, the review sheet lists the affected devices before anything is applied. Use **Cancel** to leave the network untouched.

## Add a guest or IoT network

1. On the Overview, click the **Guest** or **IoT** add tile (or the network card if it already exists).
2. Choose the network name, password, bands, and which devices should move to it.
3. Choose what the network can reach.
4. Click **Apply…** and review the impact. New networks start after the router applies the change.

Guest networks can show a QR code for phones to join.

## Change radio settings

Open the **Radios** tab (or click a radio tile):

- Choose **Auto** or **Manual** channel selection.
- Set channel, width, and transmit power where the router allows it.
- Toggle **DFS channels** or **Preferred channels only** where available.
- Click **Apply…** and review the warning: radio changes restart that band and reconnect its clients.
- Click **Revert** to discard unsaved radio edits.

The 2.4 GHz, 5 GHz, and 6 GHz spectrum strips show where the current channel sits. From 0.20.13, a radio with width **Auto** still draws its channel block instead of a blank band.

## Set up multi-link (Wi-Fi 7)

Open the **Multi-link** tab or choose a multi-link suggestion:

1. Click **Set Up Multi-Link…**.
2. Set the network name and password (or reuse the fast network's password).
3. Review and apply.

Devices that cannot use multi-link stay on their existing network. Use **Revert** before applying to discard changes.

## Safety notes

- Changing Wi-Fi settings restarts radios and disconnects clients. Do not apply changes while you are configuring the router over Wi-Fi if you can use a wired connection instead.
- Some radio features need SSH; if Routewell says SSH is required, see [Set up SSH](Set-up-SSH.md).
- Beta software: check the review sheet before applying changes that affect devices other people use.
