import RoutewellKit
import SwiftUI

/// Network: seven segments in the toolbar. Wi-Fi reuses the Wi-Fi screen's
/// overview, Ports reuses Router › Ports, and DHCP reads the router's leases
/// over SSH. Map, Health, and Quality are next.
struct NetworkScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(AppEnvironment.self) private var environment

    private var tab: NetworkTab {
        NetworkTab(rawValue: model.subpages[.network] ?? "") ?? .overview
    }

    var body: some View {
        Group {
            switch tab {
            case .overview:
                NetworkOverviewSegment()
            case .wiFi:
                wifiTab
            case .ports:
                RouterSSHSegment(segment: .ports)
            case .dhcp:
                NetworkDHCPSegment()
            case .map, .health, .quality:
                NetworkComingSoon(tab: tab)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The same overview as the Wi-Fi screen: the air map, the networks by
    /// name, the suggestions, and one tile per radio.
    @ViewBuilder private var wifiTab: some View {
        if model.wifiCapability.state == .unsupported {
            FeatureUnavailableView(title: "Wi-Fi", capability: model.wifiCapability)
        } else if let wireless = model.wireless, let overview = environment.wifi.overview {
            VStack(spacing: 0) {
                WiFiNotes()
                ScrollView {
                    WiFiOverviewView(overview: overview, wireless: wireless)
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
        } else if model.session.lease == nil && !model.session.switching {
            ContentUnavailableView(
                "No router connected", systemImage: "wifi",
                description: Text("Connect a router to see its Wi-Fi."))
        } else if let failure = model.wifiFreshness.failure {
            ContentUnavailableView {
                Label("Wi-Fi unavailable", systemImage: "wifi.exclamationmark")
            } description: {
                Text(failure.failureCategory.message)
            } actions: {
                Button("Refresh") { environment.refresh.refreshNow() }
                    .disabled(!environment.refresh.isAvailable || model.isRefreshing)
            }
        } else {
            ProgressView("Loading Wi-Fi…")
        }
    }
}

// MARK: - Overview

struct NetworkOverviewSegment: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let snapshot = model.snapshot {
                    HeaderInset(title: "Connection") {
                        RouterRows(rows: [
                            RouterRowModel(label: "Router", value: snapshot.router.model ?? RouterFormat.unknown),
                            RouterRowModel(
                                label: "Hostname", value: snapshot.router.hostname ?? RouterFormat.unknown, monospaced: true),
                            RouterRowModel(
                                label: "Firmware", value: snapshot.router.firmware ?? RouterFormat.unknown, monospaced: true),
                            RouterRowModel(
                                label: "LAN address", value: snapshot.router.lanAddress ?? RouterFormat.unknown, monospaced: true),
                            RouterRowModel(
                                label: "Internet", value: snapshot.internet.reachability.label,
                                tone: snapshot.internet.reachability.tone),
                            RouterRowModel(
                                label: "WAN gateway", value: snapshot.internet.gateway ?? RouterFormat.unknown, monospaced: true),
                        ])
                    }
                    HeaderInset(title: "Clients and protection") {
                        RouterRows(rows: [
                            RouterRowModel(label: "Active clients", value: count(snapshot.clients.activeCount)),
                            RouterRowModel(
                                label: "Wi-Fi clients online",
                                value: snapshot.clients.onlineWiFi.map { $0.formatted() } ?? RouterFormat.unknown),
                            RouterRowModel(
                                label: "AdGuard Home", value: snapshot.adGuard.reachability.label,
                                tone: snapshot.adGuard.reachability.tone),
                            RouterRowModel(
                                label: "AdGuard version", value: snapshot.adGuard.version ?? RouterFormat.unknown,
                                monospaced: true),
                        ])
                    }
                    HeaderInset(title: "Network interfaces", footnote: portsFootnote) {
                        RouterRows(rows: [
                            RouterRowModel(label: "Ethernet ports", value: portsValue),
                            RouterRowModel(label: "DHCP leases", value: dhcpValue),
                        ])
                    }
                } else {
                    ContentUnavailableView(
                        "No router connected", systemImage: "globe",
                        description: Text("Connect a router to see its network overview."))
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    private var portsValue: String {
        guard let ports = model.ports else { return "Set up SSH on Router" }
        let up = ports.ports.filter { $0.link == .up }.count
        return "\(up) of \(ports.ports.count) connected"
    }

    private var portsFootnote: String {
        model.ports == nil
            ? "Port status and DHCP leases are read over SSH. Turn on SSH in Settings › Router."
            : "Ethernet and DHCP data are read from the router; see the Ports and DHCP tabs for details."
    }

    private var dhcpValue: String {
        guard let leases = model.dhcpLeases else { return "Set up SSH on Router" }
        return leases.count == 1 ? "1 lease" : "\(leases.count) leases"
    }

    private func count(_ value: Observed<Int>) -> String {
        if case .value(let number) = value { return number.formatted() }
        return RouterFormat.unknown
    }
}

// MARK: - DHCP

struct NetworkDHCPSegment: View {
    @Environment(AppModel.self) private var model
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        switch RouterSSHState(configured: model.sshConfigured, probe: model.sshProbe) {
        case .notSetUp:
            SSHRequiredView(title: "DHCP")
        case .checking:
            ProgressView("Checking the SSH connection…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case .unavailable(let title, let message):
            ContentUnavailableView {
                Label(title, systemImage: "terminal")
            } description: {
                Text(message)
            } actions: {
                Button("Check Again") { environment.refresh.reprobeSSH() }
                Button("Open Router Settings") { SSHRequiredView.openRouterSettings(model, open: { openSettings() }) }
            }
        case .ready:
            if let leases = model.dhcpLeases {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HeaderInset(
                            title: "DHCP leases",
                            footnote:
                                "Read from /tmp/dhcp.leases over SSH. This is the router's active lease table, not a reservation list."
                        ) {
                            InsetTable(
                                columns: Self.columns, rows: leases.map(Self.row), emptyText: "The router reported no DHCP leases"
                            )
                        }
                        Text(leases.count == 1 ? "1 lease" : "\(leases.count) leases")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            } else if let failure = model.dhcpFreshness.failure {
                ContentUnavailableView(
                    "DHCP leases unavailable", systemImage: "exclamationmark.triangle",
                    description: Text(failure.failureCategory.message))
            } else {
                ProgressView("Reading DHCP leases over SSH…").frame(maxWidth: .infinity, minHeight: 200)
            }
        }
    }

    static let columns = ["IP address", "Hostname", "MAC address", "Lease expires"]

    static func row(_ lease: DHCPLease) -> [RouterCell] {
        let expiry: String =
            if let expiry = lease.expiry {
                expiry.formatted(.dateTime.month(.abbreviated).day().hour().minute())
            } else {
                "Never / unknown"
            }
        return [
            RouterCell(text: lease.ip.description, monospaced: true),
            RouterCell(text: lease.hostname ?? "Unknown"),
            RouterCell(text: lease.mac.colonSeparated, monospaced: true),
            RouterCell(text: expiry, monospaced: true),
        ]
    }
}

/// A segment that has not been built yet says so plainly.
private struct NetworkComingSoon: View {
    let tab: NetworkTab

    var body: some View {
        ContentUnavailableView {
            Label("\(tab.rawValue) is next", systemImage: "hammer")
        } description: {
            Text("Network › \(tab.rawValue) is being built. Overview, Wi-Fi, DHCP, and Ports are available now.")
        }
    }
}
