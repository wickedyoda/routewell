# Use the Network screen

Open **Network** in the sidebar. All seven segments are available: **Overview**, **Map**, **Wi-Fi**, **DHCP**, **Ports**, **Health**, and **Quality**.

## Overview

Router, internet, AdGuard Home, client counts, Ethernet port count, and DHCP lease count at a glance.

## Map

Shows the WAN/router, enabled Wi-Fi networks by band and role, and the client list with connection detail, address, and online state. The map is logical (from router-reported data), not a physical cable map.

## Wi-Fi

The same overview as the Wi-Fi screen: the air map of Wi-Fi devices, network cards, suggestions, and radio tiles. See [Manage Wi-Fi](Manage-Wi-Fi.md).

## DHCP

Lists active leases from `/tmp/dhcp.leases` over SSH: IP address, hostname, MAC address, and lease expiry. If SSH is off, the segment explains what is needed and offers **Open Router Settings**. See [Set up SSH](Set-up-SSH.md).

## Ports

Ethernet interface names, link state, speed, duplex, RX/TX bytes, and errors/drops, plus session link-change history. Also reads over SSH.

## Health

Shows the session health checks for router, internet, AdGuard Home, and clients — reachability, data availability, freshness, refresh failures, and in-progress refreshes. Data older than an hour is marked stale.

## Quality

Read-only quality signals: WAN gateway latency, Ethernet errors/drops across interfaces, Wi-Fi client signal when reported, Wi-Fi clients by band, and DHCP lease expiry. When the router does not report a value, the row says Unknown rather than inventing a score.
