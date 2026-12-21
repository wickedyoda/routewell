import Foundation

/// The zip a person saves from Settings › General › Export Logs…: this
/// session's redacted diagnostic events plus the app facts that make them
/// readable elsewhere. Written here as a plain stored zip, so it needs no
/// subprocess and behaves the same in the sandbox as in a test.
public enum LogBundle {
    public static let sessionLogName = "session-log.json"
    public static let appInfoName = "app-info.txt"
    public static let readMeName = "README.txt"

    /// Builds the archive: `session-log.json` (the same redacted JSON the
    /// Logs screen copies), `app-info.txt` (the given key/value facts),
    /// `system-details.sealed.json` when `sealedDetails` is given (already
    /// sealed by `SealedDetails`), and a short README.
    public static func zip(
        events: [LogEvent], appInfo: [String: String], sealedDetails: Data? = nil, now: Date = .now
    ) throws -> Data {
        let log = try LogRedactor.export(events)
        let info = Data(appInfoText(appInfo).utf8)
        let readMe = Data(readMeText(events: events.count, hasSealedDetails: sealedDetails != nil, now: now).utf8)
        var entries = [
            StoredZip.Entry(name: sessionLogName, data: log),
            StoredZip.Entry(name: appInfoName, data: info),
        ]
        if let sealedDetails {
            entries.append(StoredZip.Entry(name: SealedDetails.fileName, data: sealedDetails))
        }
        entries.append(StoredZip.Entry(name: readMeName, data: readMe))
        return StoredZip.archive(entries, now: now)
    }

    /// `key: value` lines, sorted by key, ending in a newline.
    public static func appInfoText(_ appInfo: [String: String]) -> String {
        appInfo.keys.sorted().map { "\($0): \(appInfo[$0] ?? "")\n" }.joined()
    }

    private static func readMeText(events: Int, hasSealedDetails: Bool, now: Date) -> String {
        let stamp = ISO8601DateFormatter().string(from: now)
        let sealed =
            hasSealedDetails
            ? """
            system-details.sealed.json  Optional identifying details (this Mac's host name and
                            user name, macOS version and chip, the selected router's name and
                            address), sealed to the Routewell diagnostics key with a fresh key per
                            export. It cannot be read without the private key.
            """
            : ""
        return """
            Routewell log export
            Exported: \(stamp)
            Events: \(events)

            session-log.json  This app session's diagnostic events, redacted the same way
                              as Logs › Copy redacted JSON: no router addresses, credentials,
                              session tokens, device names, or request bodies.
            app-info.txt      App name, version, build, and macOS version. No hardware details.
            \(sealed)
            The log is this session only; Routewell keeps no log files on disk.
            """
    }
}

/// A minimal zip writer: one local header and central directory record per
/// entry, method 0 (stored), UTF-8 names. Enough for the small text files a
/// log export holds; every zip tool reads it.
public enum StoredZip {
    public struct Entry: Sendable {
        public let name: String
        public let data: Data

        public init(name: String, data: Data) {
            self.name = name
            self.data = data
        }
    }

    public static func archive(_ entries: [Entry], now: Date = .now) -> Data {
        var archive = Data()
        var directory = Data()
        let stamp = dosStamp(now)
        for entry in entries {
            let name = Data(entry.name.utf8)
            let checksum = crc32(entry.data)
            let size = UInt32(entry.data.count)
            let offset = UInt32(archive.count)
            archive.appendLE(UInt32(0x0403_4b50))  // local file header
            archive.appendLE(UInt16(20))  // version needed
            archive.appendLE(UInt16(0x0800))  // names are UTF-8
            archive.appendLE(UInt16(0))  // stored
            archive.appendLE(stamp.time)
            archive.appendLE(stamp.date)
            archive.appendLE(checksum)
            archive.appendLE(size)
            archive.appendLE(size)
            archive.appendLE(UInt16(name.count))
            archive.appendLE(UInt16(0))  // extra length
            archive.append(name)
            archive.append(entry.data)

            directory.appendLE(UInt32(0x0201_4b50))  // central directory record
            directory.appendLE(UInt16(20))  // version made by
            directory.appendLE(UInt16(20))  // version needed
            directory.appendLE(UInt16(0x0800))
            directory.appendLE(UInt16(0))
            directory.appendLE(stamp.time)
            directory.appendLE(stamp.date)
            directory.appendLE(checksum)
            directory.appendLE(size)
            directory.appendLE(size)
            directory.appendLE(UInt16(name.count))
            directory.appendLE(UInt16(0))  // extra length
            directory.appendLE(UInt16(0))  // comment length
            directory.appendLE(UInt16(0))  // disk number
            directory.appendLE(UInt16(0))  // internal attributes
            directory.appendLE(UInt32(0))  // external attributes
            directory.appendLE(offset)
            directory.append(name)
        }
        let directoryOffset = UInt32(archive.count)
        archive.append(directory)
        archive.appendLE(UInt32(0x0605_4b50))  // end of central directory
        archive.appendLE(UInt16(0))  // this disk
        archive.appendLE(UInt16(0))  // disk with the directory
        archive.appendLE(UInt16(entries.count))
        archive.appendLE(UInt16(entries.count))
        archive.appendLE(UInt32(directory.count))
        archive.appendLE(directoryOffset)
        archive.appendLE(UInt16(0))  // comment length
        return archive
    }

    /// The MS-DOS time and date fields: local time, two-second resolution.
    private static func dosStamp(_ date: Date) -> (time: UInt16, date: UInt16) {
        let calendar = Calendar(identifier: .gregorian)
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let year = max((parts.year ?? 1980) - 1980, 0)
        let time = UInt16(((parts.hour ?? 0) << 11) | ((parts.minute ?? 0) << 5) | ((parts.second ?? 0) / 2))
        let day = UInt16((year << 9) | ((parts.month ?? 1) << 5) | (parts.day ?? 1))
        return (time, day)
    }

    private static let crcTable: [UInt32] = {
        (0..<256).map { index -> UInt32 in
            var value = UInt32(index)
            for _ in 0..<8 {
                value = value & 1 == 1 ? 0xEDB8_8320 ^ (value >> 1) : value >> 1
            }
            return value
        }
    }()

    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in data {
            crc = crcTable[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
        }
        return crc ^ 0xFFFF_FFFF
    }
}

extension Data {
    fileprivate mutating func appendLE(_ value: UInt16) {
        append(UInt8(value & 0xFF))
        append(UInt8(value >> 8))
    }

    fileprivate mutating func appendLE(_ value: UInt32) {
        append(UInt8(value & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
        append(UInt8((value >> 16) & 0xFF))
        append(UInt8((value >> 24) & 0xFF))
    }
}
