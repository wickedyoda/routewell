import AppKit
import RoutewellKit
import SwiftUI
import UniformTypeIdentifiers

/// App settings only. The router login and the trusted certificate moved to
/// the Router tab. Diagnostics live here: logs are session-only, redacted, and
/// carry no hardware or personal details unless the person asks for the sealed
/// details file.
struct AdvancedSettingsTab: View {
    let environment: AppEnvironment
    @State private var exportMessage: String?
    @State private var exporting = false
    @State private var includeDetails = false

    var body: some View {
        Form {
            Section {
                LabeledContent("Logs", value: "Session only")
                Toggle("Include identifying details (encrypted)", isOn: $includeDetails)
                Button("Collect & Export Logs…", systemImage: "square.and.arrow.up") { exportLogs() }
                    .disabled(exporting)
                if let exportMessage {
                    Text(exportMessage).font(.caption).foregroundStyle(.secondary)
                }
            } header: {
                Text("Diagnostics")
            } footer: {
                Text(
                    "Saves this session's log and the app version as a zip you choose where to keep. Logs leave out router and device addresses, credentials, device names, and all hardware information. With the toggle on, identifying details are sealed with a fresh key to your diagnostics key, so only you can read that file."
                )
            }
        }
    }

    /// Saves the log zip wherever the person chooses. The save panel runs on
    /// the main actor; the archive is built and written after it closes.
    private func exportLogs() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.zip]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = Self.logsFileName(.now)
        guard panel.runModal() == .OK, let destination = panel.url else { return }
        let sealed: Data?
        if includeDetails {
            do {
                sealed = try Self.sealedDetails(environment: environment)
            } catch {
                exportMessage = "The details could not be encrypted. Nothing was saved."
                return
            }
        } else {
            sealed = nil
        }
        exporting = true
        Task {
            defer { exporting = false }
            do {
                let data = try await environment.logging.exportBundle(
                    appInfo: Self.appInfo(), sealedDetails: sealed)
                try data.write(to: destination, options: .atomic)
                exportMessage = "Logs saved to \(destination.lastPathComponent)."
            } catch {
                exportMessage = "The log archive could not be saved."
            }
        }
    }

    /// "Routewell-Logs-2026-12-14-1355.zip": local time, minute resolution.
    static func logsFileName(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HHmm"
        return "Routewell-Logs-\(formatter.string(from: date)).zip"
    }

    /// The facts written to `app-info.txt` inside the export. No hardware,
    /// host name, user name, or network address is included here.
    static func appInfo(
        _ info: [String: Any]? = Bundle.main.infoDictionary,
        processInfo: ProcessInfo = .processInfo
    ) -> [String: String] {
        [
            "app": "Routewell",
            "version": info?["CFBundleShortVersionString"] as? String ?? "Unknown",
            "build": info?["CFBundleVersion"] as? String ?? "Unknown",
            "macOS": processInfo.operatingSystemVersionString,
        ]
    }

    /// The identifying details that only travel sealed: this Mac's name and
    /// user, the chip, and the selected router's name and address.
    @MainActor
    static func sealedDetails(
        environment: AppEnvironment,
        info: [String: Any]? = Bundle.main.infoDictionary,
        processInfo: ProcessInfo = .processInfo
    ) throws -> Data {
        var details = appInfo(info, processInfo: processInfo)
        details["architecture"] = architecture
        details["hostname"] = processInfo.hostName
        details["user"] = NSUserName()
        if let profile = environment.persistence.selectedProfile {
            details["routerName"] = profile.name
            if let endpoint = profile.liveEndpoint {
                details["routerAddress"] = "\(endpoint.host):\(endpoint.port)"
            }
        }
        let json = try JSONSerialization.data(withJSONObject: details, options: [.prettyPrinted, .sortedKeys])
        return try SealedDetails.seal(json)
    }

    private static var architecture: String {
        #if arch(arm64)
            "arm64"
        #elseif arch(x86_64)
            "x86_64"
        #else
            "unknown"
        #endif
    }
}
