import Foundation
import RoutewellKit
import Testing

@testable import Routewell

@MainActor
@Test func logsFileNameIsATimestampedZipName() {
    var components = DateComponents()
    components.year = 2026
    components.month = 12
    components.day = 14
    components.hour = 13
    components.minute = 55
    let date = Calendar(identifier: .gregorian).date(from: components) ?? .now
    #expect(AdvancedSettingsTab.logsFileName(date) == "Routewell-Logs-2026-12-14-1355.zip")
}

@MainActor
@Test func appInfoCarriesOnlyVersionBuildAndMacOS() {
    let info = AdvancedSettingsTab.appInfo(
        ["CFBundleShortVersionString": "0.20.6", "CFBundleVersion": "12", "CFBundleIdentifier": "com.simonsolts.Routewell"])
    #expect(info["app"] == "Routewell")
    #expect(info["version"] == "0.20.6")
    #expect(info["build"] == "12")
    #expect(info["macOS"] == ProcessInfo.processInfo.operatingSystemVersionString)
    #expect(Set(info.keys) == ["app", "version", "build", "macOS"])
    #expect(info["bundleIdentifier"] == nil)
    #expect(info["architecture"] == nil)
    #expect(info["hostname"] == nil)
}

@MainActor
@Test func loggingControllerExportBundleIsAZipOfTheSessionLog() async throws {
    let controller = LoggingController(model: AppModel(mode: .mock))
    await controller.eventLog.record(LogEvent(level: .warning, kind: .transport, message: "rpc login failed accessDenied"))
    let archive = try await controller.exportBundle(appInfo: ["version": "0.20.6"])
    #expect(archive.starts(with: [0x50, 0x4B, 0x03, 0x04]))
    let text = String(decoding: archive, as: UTF8.self)
    #expect(text.contains("session-log.json"))
    #expect(text.contains("app-info.txt"))
    #expect(text.contains("rpc login failed accessDenied"))
}

@MainActor
@Test func loggingControllerExportBundleAddsTheSealedDetailsFileWhenGiven() async throws {
    let controller = LoggingController(model: AppModel(mode: .mock))
    let sealed = Data("{\"sealed\":true}".utf8)
    let archive = try await controller.exportBundle(appInfo: ["version": "0.20.6"], sealedDetails: sealed)
    let text = String(decoding: archive, as: UTF8.self)
    #expect(text.contains(SealedDetails.fileName))
    #expect(text.contains("session-log.json"))
    #expect(text.contains("app-info.txt"))
}
