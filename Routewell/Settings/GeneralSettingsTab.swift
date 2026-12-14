import AppKit
import RoutewellKit
import SwiftUI
import UniformTypeIdentifiers

/// App settings only.
struct GeneralSettingsTab: View {
    let environment: AppEnvironment
    @Environment(AppModel.self) private var model
    @State private var exportMessage: String?
    @State private var exporting = false

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                Toggle("Show in menu bar", isOn: $model.showInMenuBar)
                Toggle("Show Dock icon", isOn: .constant(true)).disabled(true)
                Toggle("Open at login", isOn: .constant(false)).disabled(true)
            } footer: {
                Text("Menu bar visibility is saved on this Mac. Login items and Dock visibility are not available yet.")
            }
            Section {
                Picker("Refresh every", selection: $model.refreshIntervalSeconds) {
                    Text("15 seconds").tag(15)
                    Text("30 seconds").tag(30)
                    Text("60 seconds").tag(60)
                }
                Toggle("Pause refreshing when hidden", isOn: $model.pauseWhenHidden)
                Picker("Appearance", selection: .constant("System")) { Text("System").tag("System") }.disabled(true)
            } footer: {
                Text(
                    "Refresh settings are saved on this Mac. When paused with the window hidden, the menu bar refreshes every 60 seconds. Appearance follows macOS."
                )
            }
            Section {
                LabeledContent("Version", value: Self.versionText(Bundle.main.infoDictionary))
                LabeledContent("Router", value: model.session.expectedToken?.profileID ?? "Not connected")
            }
            Section {
                Button("Export Logs…", systemImage: "square.and.arrow.up") { exportLogs() }
                    .disabled(exporting)
                if let exportMessage {
                    Text(exportMessage).font(.caption).foregroundStyle(.secondary)
                }
            } header: {
                Text("Diagnostics")
            } footer: {
                Text(
                    "Saves this session's diagnostic events and app details as a zip. Credentials and router addresses are left out."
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
        exporting = true
        Task {
            defer { exporting = false }
            do {
                let data = try await environment.logging.exportBundle(appInfo: Self.appInfo())
                try data.write(to: destination, options: .atomic)
                exportMessage = "Logs saved to \(destination.lastPathComponent)."
            } catch {
                exportMessage = "The log archive could not be saved."
            }
        }
    }

    /// "0.15.2 (3)": the version and build number from the app's Info.plist.
    static func versionText(_ info: [String: Any]?) -> String {
        let version = info?["CFBundleShortVersionString"] as? String ?? "Unknown"
        guard let build = info?["CFBundleVersion"] as? String else { return version }
        return "\(version) (\(build))"
    }

    /// "Routewell-Logs-2026-12-14-1355.zip": local time, minute resolution.
    static func logsFileName(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HHmm"
        return "Routewell-Logs-\(formatter.string(from: date)).zip"
    }

    /// The facts written to `app-info.txt` inside the export.
    static func appInfo(
        _ info: [String: Any]? = Bundle.main.infoDictionary,
        processInfo: ProcessInfo = .processInfo
    ) -> [String: String] {
        [
            "app": "Routewell",
            "version": info?["CFBundleShortVersionString"] as? String ?? "Unknown",
            "build": info?["CFBundleVersion"] as? String ?? "Unknown",
            "bundleIdentifier": info?["CFBundleIdentifier"] as? String ?? "Unknown",
            "macOS": processInfo.operatingSystemVersionString,
            "architecture": architecture,
        ]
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
