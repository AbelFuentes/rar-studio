import Foundation

/// Resolves an imported file against the files on disk.
///
/// Directory listing and signature probing live here; the naming rules stay in
/// the domain (`ArchiveVolumeResolver`).
struct ArchiveVolumeDiscResolver {
    var fileManager: FileManager = .default

    func resolve(url: URL) -> ArchiveVolumeResolution {
        let directory = url.deletingLastPathComponent()
        let siblings = (try? fileManager.contentsOfDirectory(atPath: directory.path)) ?? []

        let needsSignatureProbe = ArchiveVolumeNaming.parse(fileName: url.displayFileName)?.role == .ambiguous
        let isRAR = needsSignatureProbe ? ArchiveSignatureReader.isRARArchive(at: url) : true

        return ArchiveVolumeResolver.resolve(
            url: url,
            siblingFileNames: siblings,
            isRARArchive: isRAR
        )
    }

    /// Total size of the resolved volume files, when they can be read.
    func totalByteSize(of volumes: [URL]) -> Int64? {
        var total: Int64 = 0
        var foundAny = false
        for url in volumes {
            guard let attributes = try? fileManager.attributesOfItem(atPath: url.path),
                  let size = attributes[.size] as? NSNumber else { continue }
            total += size.int64Value
            foundAny = true
        }
        return foundAny ? total : nil
    }
}
