import Foundation

/// Decoded shape of `lsar -json` output, as produced by lsar 1.10.x.
///
/// Keys keep the tool's names via `CodingKeys`; every field except the file name
/// is optional so partial output never crashes the parser.
struct LSARListing: Decodable, Sendable {
    var formatVersion: Int?
    var formatName: String?
    var errorCode: Int?
    var contents: [LSAREntry]?
    var properties: LSARProperties?

    enum CodingKeys: String, CodingKey {
        case formatVersion = "lsarFormatVersion"
        case formatName = "lsarFormatName"
        case errorCode = "lsarError"
        case contents = "lsarContents"
        case properties = "lsarProperties"
    }
}

struct LSARProperties: Decodable, Sendable {
    var archiveName: String?
    var volumes: [String]?
    var isEncrypted: Bool?
    var isSolid: Bool?
    var isCorrupted: Bool?

    enum CodingKeys: String, CodingKey {
        case archiveName = "XADArchiveName"
        case volumes = "XADVolumes"
        case isEncrypted = "XADIsEncrypted"
        case isSolid = "XADIsSolid"
        case isCorrupted = "XADIsCorrupted"
    }
}

struct LSAREntry: Decodable, Sendable {
    var fileName: String
    var fileSize: LSARInteger?
    var compressedSize: LSARInteger?
    var isDirectory: Bool?
    var isLink: Bool?
    var isEncrypted: Bool?
    var isCorrupted: Bool?
    var modificationDate: String?
    var index: Int?

    enum CodingKeys: String, CodingKey {
        case fileName = "XADFileName"
        case fileSize = "XADFileSize"
        case compressedSize = "XADCompressedSize"
        case isDirectory = "XADIsDirectory"
        case isLink = "XADIsLink"
        case isEncrypted = "XADIsEncrypted"
        case isCorrupted = "XADIsCorrupted"
        case modificationDate = "XADLastModificationDate"
        case index = "XADIndex"
    }
}

/// Accepts JSON numbers that lsar may emit as integers, doubles or strings.
struct LSARInteger: Decodable, Sendable {
    let value: Int64?

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            value = nil
        } else if let integer = try? container.decode(Int64.self) {
            value = integer
        } else if let double = try? container.decode(Double.self) {
            value = Int64(double)
        } else if let string = try? container.decode(String.self) {
            value = Int64(string)
        } else {
            value = nil
        }
    }
}
