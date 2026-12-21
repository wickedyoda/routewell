import RoutewellKit
import SwiftUI

/// Network: seven segments in the toolbar. Wi-Fi reuses the Wi-Fi screen's
/// overview and Ports reuses Router › Ports (both read over the same services);
/// the remaining segments are being built.
struct NetworkScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(AppEnvironment.self) private var environment

    private var tab: NetworkTab {
        NetworkTab(rawValue: model.subpages[.network] ?? "") ?? .overview
    }

    var body: some View {
        Group {
            switch tab {
            case .wiFi:
                wifiTab
            case .ports:
                RouterSSHSegment(segment: .ports)
            case .overview, .map, .dhcp, .health, .quality:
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

/// A segment that has not been built yet says so plainly.
private struct NetworkComingSoon: View {
    let tab: NetworkTab

    var body: some View {
        ContentUnavailableView {
            Label("\(tab.rawValue) is next", systemImage: "hammer")
        } description: {
            Text("Network › \(tab.rawValue) is being built. Wi-Fi and Ports are available now.")
        }
    }
}
