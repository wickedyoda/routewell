import RoutewellKit
import SwiftUI

/// Network: seven segments in the toolbar. Wi-Fi reuses the Wi-Fi screen's
/// overview, Ports reuses Router › Ports, and DHCP reads the router's leases
/// over SSH. Map, Health, and Quality build their views from the session's
/// client, health-check, port, and lease data.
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
            case .map:
                NetworkMapSegment()
            case .wiFi:
                wifiTab
            case .ports:
                RouterSSHSegment(segment: .ports)
            case .dhcp:
                NetworkDHCPSegment()
            case .health:
                NetworkHealthSegment()
            case .quality:
                NetworkQualitySegment()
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

// MARK: - Map

struct NetworkMapSegment: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let snapshot = model.snapshot {
                    HeaderInset(title: "WAN and router") {
                        RouterRows(rows: [
                            RouterRowModel(label: "Router", value: snapshot.router.model ?? RouterFormat.unknown),
                            RouterRowModel(
                                label: "Internet", value: snapshot.internet.reachability.label,
                                tone: snapshot.internet.reachability.tone),
                            RouterRowModel(
                                label: "WAN gateway", value: snapshot.internet.gateway ?? RouterFormat.unknown, monospaced: true),
                            RouterRowModel(
                                label: "WAN protocol", value: snapshot.internet.wanProtocol ?? RouterFormat.unknown,
                                monospaced: true),
                        ])
                    }
                    HeaderInset(
                        title: "Wireless networks",
                        footnote: "Enabled networks reported by the router's Wi-Fi configuration."
                    ) {
                        InsetTable(columns: Self.wifiColumns, rows: wifiRows, emptyText: "No enabled Wi-Fi networks reported")
                    }
                    HeaderInset(
                        title: "Connected clients",
                        footnote:
                            "Clients reported by the router. Connection detail is shown only when the router reports it; the map is logical, not a physical cable map."
                    ) {
                        InsetTable(columns: Self.clientColumns, rows: clientRows, emptyText: "The router reported no clients")
                    }
                } else {
                    ContentUnavailableView(
                        "No router connected", systemImage: "map",
                        description: Text("Connect a router to see its network map."))
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    static let wifiColumns = ["Network", "Band", "Role"]
    static let clientColumns = ["Device", "Connection", "Address", "State"]

    private var wifiRows: [[RouterCell]] {
        guard let radios = model.wireless?.radios else { return [] }
        return radios.flatMap { radio in
            radio.networks.filter(\.isOn).map { network in
                let role: String =
                    switch network.kind {
                    case .guest: "Guest"
                    case .iot: "IoT"
                    case .main: "Main"
                    case nil: RouterFormat.unknown
                    }
                return [
                    RouterCell(text: network.ssid ?? "Hidden"),
                    RouterCell(text: radio.band.map { WiFiFormat.band($0) } ?? RouterFormat.dash, monospaced: true),
                    RouterCell(text: role),
                ]
            }
        }
    }

    private var clientRows: [[RouterCell]] {
        guard let clients = model.clientInventory?.clients else { return [] }
        return clients.map { client in
            let name = ClientNaming.automatic(client: client, record: nil).text ?? client.mac.colonSeparated
            let connection: String =
                switch client.connection.medium {
                case .value(.wifi):
                    ["Wi-Fi", client.connection.band, client.connection.ssid != nil ? client.connection.ssid : nil].compactMap {
                        $0
                    }.joined(separator: " · ")
                case .value(.wired):
                    ["Wired", client.connection.interface].compactMap { $0 }.joined(separator: " · ")
                default:
                    client.connection.interface ?? RouterFormat.unknown
                }
            let state: RouterCell =
                switch client.online {
                case .value(true): RouterCell(text: "Online", tone: .healthy)
                case .value(false): RouterCell(text: "Offline", tone: .unknown)
                default: RouterCell(text: RouterFormat.unknown, tone: .unknown)
                }
            return [
                RouterCell(text: name),
                RouterCell(text: connection, monospaced: true),
                RouterCell(text: client.ip ?? RouterFormat.dash, monospaced: true),
                state,
            ]
        }
    }
}

// MARK: - Health

struct NetworkHealthSegment: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HeaderInset(
                    title: "Health checks",
                    footnote: "Derived from this session's refreshes. Data older than one hour is marked stale."
                ) {
                    if model.healthChecks.isEmpty {
                        Text("No health checks yet. Connect a router and refresh.")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                    } else {
                        RouterRows(rows: model.healthChecks.map(Self.row))
                    }
                }
                if let snapshot = model.snapshot {
                    HeaderInset(title: "Connection summary") {
                        RouterRows(rows: [
                            RouterRowModel(
                                label: "Router", value: snapshot.router.reachability.label,
                                tone: snapshot.router.reachability.tone),
                            RouterRowModel(
                                label: "Internet", value: snapshot.internet.reachability.label,
                                tone: snapshot.internet.reachability.tone),
                            RouterRowModel(
                                label: "AdGuard Home", value: snapshot.adGuard.reachability.label,
                                tone: snapshot.adGuard.reachability.tone),
                        ])
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    static func row(_ check: HealthCheck) -> RouterRowModel {
        RouterRowModel(
            label: label(check.kind),
            detail: detail(check),
            value: value(check.state),
            tone: check.tone,
            monospaced: false
        )
    }

    static func label(_ kind: HealthCheck.Kind) -> String {
        switch kind {
        case .reachability(let area): "\(areaLabel(area)) reachable"
        case .data(let area): "\(areaLabel(area)) data"
        case .freshness(let area): "\(areaLabel(area)) freshness"
        case .refreshFailure(let area, _): "\(areaLabel(area)) refresh"
        case .refreshing(let area): "\(areaLabel(area)) refresh"
        }
    }

    static func value(_ state: HealthCheck.State) -> String {
        switch state {
        case .connected: "Connected"
        case .unreachable: "Unreachable"
        case .available: "Available"
        case .unknown: RouterFormat.unknown
        case .fresh: "Fresh"
        case .stale: "Stale"
        case .neverLoaded: "Never loaded"
        case .recentlyFailed: "Failed"
        case .refreshing: "Refreshing"
        }
    }

    static func detail(_ check: HealthCheck) -> String? {
        switch check.state {
        case .recentlyFailed(let category): category.failureCategory.message
        case .refreshing: check.tone == .inProgress ? "A refresh is running" : nil
        case .stale: "No successful read in the last hour"
        default: nil
        }
    }

    static func areaLabel(_ area: DataArea) -> String {
        switch area {
        case .router: "Router"
        case .routerDetail: "Router details"
        case .internet: "Internet"
        case .adGuard: "AdGuard Home"
        case .adGuardOverview: "AdGuard Home overview"
        case .clients: "Clients"
        case .wifi: "Wi-Fi"
        case .wifiAir: "Wi-Fi air map"
        case .ssh: "SSH"
        case .network: "Network"
        case .queryLog: "Query log"
        case .publicIP: "Public IP"
        case .maintenance: "Maintenance"
        case .vpn: "VPN"
        case .plugins: "Plugins"
        case .telemetry: "Telemetry"
        case .schedules: "Schedules"
        }
    }
}

// MARK: - Quality

struct NetworkQualitySegment: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HeaderInset(
                    title: "Quality signals",
                    footnote:
                        "Read-only quality indicators from the current session. No synthetic score is invented when the router does not report a value."
                ) {
                    RouterRows(rows: rows)
                }
                if let ports = model.ports {
                    HeaderInset(title: "Ethernet interface health") {
                        RouterRows(
                            rows: ports.ports.map { port in
                                let errors = (port.rxErrors ?? 0) + (port.txErrors ?? 0)
                                let drops = (port.rxDropped ?? 0) + (port.txDropped ?? 0)
                                let clean = errors == 0 && drops == 0
                                return RouterRowModel(
                                    label: port.name,
                                    detail: "Link \(RouterPortsModel.linkText(port.link))",
                                    value: clean ? "No errors or drops" : "\(errors) errors · \(drops) drops",
                                    tone: clean ? .healthy : .attention,
                                    monospaced: true
                                )
                            })
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    private var rows: [RouterRowModel] {
        var result: [RouterRowModel] = []
        if let latency = model.snapshot?.internet.gatewayLatencyMilliseconds {
            let tone: StatusTone = latency < 30 ? .healthy : latency < 100 ? .attention : .degraded
            result.append(
                RouterRowModel(
                    label: "WAN gateway latency", value: "\(latency.formatted(.number.precision(.fractionLength(1)))) ms",
                    tone: tone, monospaced: true))
        } else {
            result.append(RouterRowModel(label: "WAN gateway latency", value: RouterFormat.unknown, tone: .unknown))
        }

        if let ports = model.ports {
            let errors = ports.ports.reduce(0) { $0 + ($1.rxErrors ?? 0) + ($1.txErrors ?? 0) }
            let drops = ports.ports.reduce(0) { $0 + ($1.rxDropped ?? 0) + ($1.txDropped ?? 0) }
            let clean = errors == 0 && drops == 0
            result.append(
                RouterRowModel(
                    label: "Ethernet errors and drops", detail: "Across \(ports.ports.count) interfaces since boot",
                    value: clean ? "None reported" : "\(errors) errors · \(drops) drops",
                    tone: clean ? .healthy : .attention, monospaced: true))
        } else {
            result.append(
                RouterRowModel(
                    label: "Ethernet errors and drops", detail: "Set up SSH on Router to read interface counters",
                    value: RouterFormat.unknown, tone: .unknown))
        }

        let clients = model.clientInventory?.clients ?? []
        let signals = clients.compactMap { client -> Int? in
            if case .value(let value) = client.signal { return value }
            return nil
        }
        if signals.isEmpty {
            result.append(
                RouterRowModel(
                    label: "Wi-Fi signal", detail: "This firmware does not report client RSSI",
                    value: RouterFormat.unknown, tone: .unknown))
        } else {
            let weak = signals.filter { $0 <= -70 }.count
            let average = Double(signals.reduce(0, +)) / Double(signals.count)
            result.append(
                RouterRowModel(
                    label: "Wi-Fi signal",
                    detail:
                        "\(signals.count) of \(clients.count) clients report RSSI · average \(average.formatted(.number.precision(.fractionLength(0)))) dBm",
                    value: weak == 0 ? "No weak clients" : "\(weak) weak clients",
                    tone: weak == 0 ? .healthy : .attention, monospaced: true))
        }

        if let byBand = model.snapshot?.clients.onlineByBand {
            let summary = byBand.keys.sorted { $0.rawValue < $1.rawValue }.map { "\(WiFiFormat.band($0)): \(byBand[$0] ?? 0)" }
                .joined(separator: " · ")
            let multi = model.snapshot?.clients.onlineMultiLink ?? 0
            result.append(
                RouterRowModel(label: "Wi-Fi clients by band", value: multi > 0 ? "\(summary) · Multi-link: \(multi)" : summary))
        } else {
            result.append(RouterRowModel(label: "Wi-Fi clients by band", value: RouterFormat.unknown, tone: .unknown))
        }

        if let leases = model.dhcpLeases {
            let now = Date()
            let expiring = leases.filter { lease in
                guard let expiry = lease.expiry else { return false }
                return expiry > now && expiry.timeIntervalSince(now) < 24 * 60 * 60
            }.count
            result.append(
                RouterRowModel(
                    label: "DHCP leases", detail: "Active leases from the router",
                    value: expiring == 0 ? "\(leases.count) leases" : "\(leases.count) leases · \(expiring) expiring within 24 h",
                    tone: expiring == 0 ? .healthy : .attention, monospaced: true))
        } else {
            result.append(
                RouterRowModel(
                    label: "DHCP leases", detail: "Set up SSH on Router to read leases",
                    value: RouterFormat.unknown, tone: .unknown))
        }
        return result
    }
}
