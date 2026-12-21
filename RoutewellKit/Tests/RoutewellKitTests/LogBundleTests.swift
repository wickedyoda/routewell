import Foundation
import Testing

@testable import RoutewellKit

@Test func logBundleHoldsTheRedactedLogTheAppInfoAndAReadMe() throws {
    let events = [
        LogEvent(level: .info, kind: .session, message: "Application session started"),
        LogEvent(
            level: .warning, kind: .transport, message: "rpc login failed accessDenied",
            fields: ["password": "correct horse"]),
    ]
    let now = Date(timeIntervalSince1970: 1_797_000_000)
    let archive = try LogBundle.zip(events: events, appInfo: ["version": "0.20.6", "build": "12"], now: now)
    let zip = try ZipReader(archive)

    #expect(zip.names == [LogBundle.sessionLogName, LogBundle.appInfoName, LogBundle.readMeName])

    let log = try #require(zip.data(LogBundle.sessionLogName))
    #expect(log == (try LogRedactor.export(events)))
    let text = String(decoding: log, as: UTF8.self)
    #expect(!text.contains("correct horse"))
    #expect(text.contains("[REDACTED]"))

    let info = try #require(zip.data(LogBundle.appInfoName))
    #expect(String(decoding: info, as: UTF8.self) == "build: 12\nversion: 0.20.6\n")

    let readMe = try #require(zip.data(LogBundle.readMeName))
    #expect(String(decoding: readMe, as: UTF8.self).contains("Events: 2"))
}

@Test func appInfoTextSortsKeysAndEndsEachLineInANewline() {
    #expect(
        LogBundle.appInfoText(["macOS": "Version 26.0", "app": "Routewell", "build": "12"])
            == "app: Routewell\nbuild: 12\nmacOS: Version 26.0\n")
}

@Test func storedZipWritesTheStandardCRC32CheckValue() throws {
    // The standard check value: CRC32("123456789") = 0xCBF43926.
    let archive = StoredZip.archive([StoredZip.Entry(name: "check.txt", data: Data("123456789".utf8))])
    let zip = try ZipReader(archive)
    #expect(zip.crc("check.txt") == 0xCBF4_3926)
    #expect(zip.data("check.txt") == Data("123456789".utf8))
}

@Test func storedZipUsesUTF8NamesAndStoresEntriesUncompressed() throws {
    let archive = StoredZip.archive([StoredZip.Entry(name: "naïve.txt", data: Data("x".utf8))])
    let bytes = [UInt8](archive)
    #expect(bytes[6] == 0x00)  // general purpose flag, high byte
    #expect(bytes[7] == 0x08)  // bit 11: names are UTF-8
    #expect(bytes[8] == 0x00)  // method 0: stored
    let zip = try ZipReader(archive)
    #expect(zip.names == ["naïve.txt"])
}

@Test func systemUnzipReadsTheArchive() throws {
    let archive = try LogBundle.zip(
        events: [LogEvent(level: .info, kind: .session, message: "hello")],
        appInfo: ["app": "Routewell"])
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("logbundle-\(UUID().uuidString).zip")
    try archive.write(to: url)
    defer { try? FileManager.default.removeItem(at: url) }

    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
    process.arguments = ["-t", url.path]
    let output = Pipe()
    process.standardOutput = output
    process.standardError = output
    try process.run()
    process.waitUntilExit()
    #expect(process.terminationStatus == 0)
}

/// Reads the stored zip back by its central directory: enough to prove the
/// archive Routewell writes is structurally what a zip reader expects.
private struct ZipReader {
    enum ReadError: Error { case missingEnd, badDirectory, badLocal, missingEntry }

    private var entries: [(name: String, data: Data, crc: UInt32)] = []

    var names: [String] { entries.map(\.name) }

    init(_ archive: Data) throws {
        let bytes = [UInt8](archive)
        guard let end = Self.lastEndRecord(in: bytes) else { throw ReadError.missingEnd }
        let count = Int(Self.uint16(bytes, end + 10))
        var cursor = Int(Self.uint32(bytes, end + 16))
        for _ in 0..<count {
            guard Self.uint32(bytes, cursor) == 0x0201_4b50 else { throw ReadError.badDirectory }
            let crc = Self.uint32(bytes, cursor + 16)
            let size = Int(Self.uint32(bytes, cursor + 24))
            let nameLength = Int(Self.uint16(bytes, cursor + 28))
            let extraLength = Int(Self.uint16(bytes, cursor + 30))
            let commentLength = Int(Self.uint16(bytes, cursor + 32))
            let localOffset = Int(Self.uint32(bytes, cursor + 42))
            let name = String(decoding: bytes[(cursor + 46)..<(cursor + 46 + nameLength)], as: UTF8.self)
            guard Self.uint32(bytes, localOffset) == 0x0403_4b50 else { throw ReadError.badLocal }
            let localNameLength = Int(Self.uint16(bytes, localOffset + 26))
            let localExtraLength = Int(Self.uint16(bytes, localOffset + 28))
            let start = localOffset + 30 + localNameLength + localExtraLength
            entries.append((name, Data(bytes[start..<(start + size)]), crc))
            cursor += 46 + nameLength + extraLength + commentLength
        }
    }

    func data(_ name: String) -> Data? { entries.first { $0.name == name }?.data }
    func crc(_ name: String) -> UInt32? { entries.first { $0.name == name }?.crc }

    private static func lastEndRecord(in bytes: [UInt8]) -> Int? {
        let signature: [UInt8] = [0x50, 0x4B, 0x05, 0x06]
        guard bytes.count >= 22 else { return nil }
        let lowest = max(0, bytes.count - 22 - 65_535)
        for start in stride(from: bytes.count - 22, through: lowest, by: -1)
        where bytes[start..<(start + 4)].elementsEqual(signature) {
            return start
        }
        return nil
    }

    private static func uint16(_ bytes: [UInt8], _ offset: Int) -> UInt16 {
        UInt16(bytes[offset]) | UInt16(bytes[offset + 1]) << 8
    }

    private static func uint32(_ bytes: [UInt8], _ offset: Int) -> UInt32 {
        UInt32(bytes[offset]) | UInt32(bytes[offset + 1]) << 8 | UInt32(bytes[offset + 2]) << 16
            | UInt32(bytes[offset + 3]) << 24
    }
}

@Test func logBundleHoldsSealedDetailsWhenGiven() throws {
    let sealed = Data("{\"format\":\"routewell-sealed-v1\"}".utf8)
    let archive = try LogBundle.zip(
        events: [LogEvent(level: .info, kind: .session, message: "hello")],
        appInfo: ["app": "Routewell"], sealedDetails: sealed)
    let zip = try ZipReader(archive)
    #expect(zip.names == [LogBundle.sessionLogName, LogBundle.appInfoName, SealedDetails.fileName, LogBundle.readMeName])
    #expect(zip.data(SealedDetails.fileName) == sealed)
    let readMe = try #require(zip.data(LogBundle.readMeName))
    #expect(String(decoding: readMe, as: UTF8.self).contains("system-details.sealed.json"))
}
