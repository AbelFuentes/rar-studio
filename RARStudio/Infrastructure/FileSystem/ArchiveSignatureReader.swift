import Foundation

/// Minimal file-signature probe used to confirm that a split-looking file
/// (`.001`, `.002`, …) really is a RAR archive before treating it as one.
enum ArchiveSignatureReader {
    private static let rar4Signature: [UInt8] = [0x52, 0x61, 0x72, 0x21, 0x1A, 0x07, 0x00]           // Rar!\x1A\x07\x00
    private static let rar5Signature: [UInt8] = [0x52, 0x61, 0x72, 0x21, 0x1A, 0x07, 0x01, 0x00]     // Rar!\x1A\x07\x01\x00

    static func isRARArchive(at url: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? handle.close() }

        guard let data = try? handle.read(upToCount: 8), data.count >= 7 else { return false }
        let bytes = [UInt8](data)
        return Array(bytes.prefix(rar4Signature.count)) == rar4Signature
            || Array(bytes.prefix(rar5Signature.count)) == rar5Signature
    }
}
