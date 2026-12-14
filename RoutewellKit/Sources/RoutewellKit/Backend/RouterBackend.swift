public protocol RouterBackend: Sendable {
    func overview() async throws -> OverviewRefreshResult
    var clients: (any ClientsService)? { get }
    var queryLog: (any QueryLogService)? { get }
    var network: (any NetworkService)? { get }
    var maintenance: (any MaintenanceService)? { get }
    var vpn: (any VPNService)? { get }
    var plugins: (any PluginsService)? { get }
    var telemetry: (any TelemetryService)? { get }
    /// Ping and Wake for one client. `nil` hides both buttons: no mechanism
    /// exists for this router.
    var clientActions: (any ClientActionsService)? { get }
    /// The Router screen's own reads. `nil` shows the RPC segments from the
    /// Overview areas only.
    var router: (any RouterService)? { get }
    /// The Wi-Fi screen's reads.
    var wifi: (any WiFiService)? { get }
    /// The Wi-Fi screen's writes.
    var wifiControl: (any WiFiControl)? { get }
    /// SSH reads. `nil` means SSH is not set up for this profile:
    /// SSH-only segments show `SSHRequiredView` and nothing attempts SSH.
    var ssh: (any SSHService)? { get }
    /// Turn On, Stop, Handle DNS, and Restart for AdGuard Home.
    /// `nil` when the profile has no AdGuard Home connection.
    var adGuardService: (any AdGuardServiceControl)? { get }
    /// Protection on, off, and paused, and the three Protection switches
    ///. `nil` when the profile has no AdGuard Home connection:
    /// the capability is unavailable, not a transient failure.
    var adGuardSettings: (any AdGuardSettingControl)? { get }
    /// AdGuard Home › Overview's reads. `nil` without an AdGuard
    /// Home connection.
    var adGuardOverview: (any AdGuardOverviewService)? { get }
    /// Back Up Now and Restore… for AdGuard Home's config.
    /// `nil` without SSH or without an AdGuard Home connection.
    var adGuardBackups: (any AdGuardBackupControl)? { get }
    /// Releases anything the backend holds outside this process — for the
    /// live backend, the router login session. Called when a lease is
    /// replaced, the router is forgotten, or the app quits.
    func close() async
}

extension RouterBackend {
    public var clients: (any ClientsService)? { nil }
    public var queryLog: (any QueryLogService)? { nil }
    public var network: (any NetworkService)? { nil }
    public var maintenance: (any MaintenanceService)? { nil }
    public var vpn: (any VPNService)? { nil }
    public var plugins: (any PluginsService)? { nil }
    public var telemetry: (any TelemetryService)? { nil }
    public var clientActions: (any ClientActionsService)? { nil }
    public var router: (any RouterService)? { nil }
    public var wifi: (any WiFiService)? { nil }
    public var wifiControl: (any WiFiControl)? { nil }
    public var ssh: (any SSHService)? { nil }
    public var adGuardService: (any AdGuardServiceControl)? { nil }
    public var adGuardSettings: (any AdGuardSettingControl)? { nil }
    public var adGuardOverview: (any AdGuardOverviewService)? { nil }
    public var adGuardBackups: (any AdGuardBackupControl)? { nil }

    /// Nothing to release outside the process by default.
    public func close() async {}

    public func service(for area: DataArea) -> (any FeatureService)? {
        switch area {
        case .clients: clients
        case .queryLog: queryLog
        case .network: network
        case .maintenance: maintenance
        case .vpn: vpn
        case .plugins: plugins
        case .telemetry: telemetry
        case .routerDetail: router
        case .wifi: wifi
        case .ssh: ssh
        default: nil
        }
    }
}
