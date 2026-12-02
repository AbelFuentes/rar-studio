import Foundation
import Observation

/// Session-wide store of imported archives and their inspection state.
///
/// Ownership: `AppState` creates one instance and shares it with the dashboard
/// and the explorer. Inspection runs in child tasks gated by `InspectionGate`,
/// so importing many archives never launches an unbounded number of processes.
@MainActor
@Observable
final class ArchiveLibrary {
    struct Item: Identifiable, Equatable {
        let id: UUID
        let archive: Archive
        var name: String
        var role: ArchiveVolumeRole
        var volumes: [URL]
        var missingVolumes: [String]
        var byteSize: Int64?
        var status: ArchiveInspectionStatus
        var inspection: ArchiveInspection?
        var lastInspectedAt: Date?

        var isMultipart: Bool { volumes.count > 1 }
        var canInspect: Bool { role.isInspectable && missingVolumes.isEmpty }
        var volumeCountDescription: String? {
            volumes.count > 1 ? "\(volumes.count) volumes" : nil
        }
    }

    private(set) var items: [Item] = []

    private let inspector: any ArchiveInspecting
    private let volumeResolver: ArchiveVolumeDiscResolver
    private let gate: InspectionGate
    private var tasks: [UUID: Task<Void, Never>] = [:]
    private var securityScopedURLs: Set<URL> = []

    init(
        inspector: any ArchiveInspecting,
        volumeResolver: ArchiveVolumeDiscResolver = ArchiveVolumeDiscResolver(),
        maxConcurrentInspections: Int = 2
    ) {
        self.inspector = inspector
        self.volumeResolver = volumeResolver
        self.gate = InspectionGate(limit: maxConcurrentInspections)
    }

    // MARK: - Import

    /// Adds archives, groups multipart volumes, and starts inspection for each
    /// inspectable item. Returns the identifiers of the affected items.
    @discardableResult
    func add(_ archives: [Archive]) -> [UUID] {
        var affected: [UUID] = []

        for archive in archives {
            let resolution = volumeResolver.resolve(url: archive.url)
            beginSecurityScopedAccess(for: resolution.canonicalURL)

            if let existing = items.firstIndex(where: {
                $0.archive.url.standardizedFileURL == resolution.canonicalURL.standardizedFileURL
            }) {
                merge(resolution, into: existing)
                affected.append(items[existing].id)
                continue
            }

            let item = makeItem(from: resolution)
            items.append(item)
            affected.append(item.id)
            startInspectionIfPossible(itemID: item.id)
        }

        return affected
    }

    private func makeItem(from resolution: ArchiveVolumeResolution) -> Item {
        var status: ArchiveInspectionStatus = .notInspected

        switch resolution.role {
        case .recoveryVolume:
            status = .unsupported("Recovery volume")
        case .ambiguous:
            status = .failed(.unsupportedFormat(detected: nil))
        case .singleArchive, .firstVolume, .continuationVolume:
            if !resolution.missingVolumes.isEmpty {
                status = .failed(.missingVolumes(resolution.missingVolumes))
            }
        }

        return Item(
            id: UUID(),
            archive: Archive(url: resolution.canonicalURL),
            name: resolution.logicalName,
            role: resolution.role,
            volumes: resolution.volumes,
            missingVolumes: resolution.missingVolumes,
            byteSize: volumeResolver.totalByteSize(of: resolution.volumes),
            status: status,
            inspection: nil,
            lastInspectedAt: nil
        )
    }

    /// Merges a newly imported volume into the item that already owns the set.
    private func merge(_ resolution: ArchiveVolumeResolution, into index: Int) {
        let knownVolumes = Set(items[index].volumes.map(\.standardizedFileURL))
        let newVolumes = resolution.volumes.filter { !knownVolumes.contains($0.standardizedFileURL) }
        guard !newVolumes.isEmpty || items[index].missingVolumes != resolution.missingVolumes else { return }

        items[index].volumes.append(contentsOf: newVolumes)
        items[index].missingVolumes = resolution.missingVolumes
        items[index].byteSize = volumeResolver.totalByteSize(of: items[index].volumes)

        if resolution.missingVolumes.isEmpty,
           case .failed(.missingVolumes) = items[index].status {
            items[index].status = .notInspected
            startInspectionIfPossible(itemID: items[index].id)
        }
    }

    // MARK: - Inspection

    /// Inspects an item, awaiting the result. Safe to call while a run is active.
    func inspect(itemID: UUID, password: String? = nil) async {
        guard let task = beginInspection(itemID: itemID, password: password) else { return }
        await task.value
    }

    func refresh(itemID: UUID) async {
        cancelInspection(itemID: itemID)
        if let index = index(of: itemID) {
            items[index].status = items[index].inspection == nil ? .notInspected : .inspecting
        }
        await inspect(itemID: itemID)
    }

    /// Cancels a running inspection; the child process receives `SIGTERM`.
    func cancelInspection(itemID: UUID) {
        tasks[itemID]?.cancel()
        tasks[itemID] = nil
        if let index = index(of: itemID), items[index].status == .inspecting {
            items[index].status = items[index].inspection == nil ? .notInspected : .inspected
        }
    }

    private func startInspectionIfPossible(itemID: UUID) {
        guard let item = item(id: itemID), item.canInspect, item.inspection == nil else { return }
        _ = beginInspection(itemID: itemID, password: nil)
    }

    private func beginInspection(itemID: UUID, password: String?) -> Task<Void, Never>? {
        guard let index = index(of: itemID), items[index].canInspect else { return nil }

        if let running = tasks[itemID] { return running }

        items[index].status = .inspecting
        let task = Task { [weak self] in
            guard let self else { return }
            await self.runInspection(itemID: itemID, password: password)
        }
        tasks[itemID] = task
        return task
    }

    private func runInspection(itemID: UUID, password: String?) async {
        guard let item = item(id: itemID) else {
            tasks[itemID] = nil
            return
        }

        await gate.acquire()
        let outcome: Result<ArchiveInspection, ArchiveInspectionError>

        do {
            try Task.checkCancellation()
            let inspection = try await inspector.inspect(item.archive, password: password)
            outcome = .success(inspection)
        } catch is CancellationError {
            outcome = .failure(.cancelled)
        } catch let error as ArchiveInspectionError {
            outcome = .failure(error)
        } catch {
            outcome = .failure(.processFailed(exitCode: -1, message: error.localizedDescription))
        }

        await gate.release()
        finishInspection(itemID: itemID, outcome: outcome)
    }

    private func finishInspection(itemID: UUID, outcome: Result<ArchiveInspection, ArchiveInspectionError>) {
        if tasks[itemID]?.isCancelled != true {
            tasks[itemID] = nil
        }
        guard let index = index(of: itemID) else { return }

        switch outcome {
        case let .success(inspection):
            items[index].inspection = inspection
            items[index].lastInspectedAt = inspection.inspectedAt
            items[index].status = .inspected
            AppLog.inspection.info(
                "Inspected \(inspection.archiveName, privacy: .public): \(inspection.entries.count, privacy: .public) entries"
            )

            // lsar names every volume it needed; anything absent from disk means
            // the set is incomplete even though the listing succeeded.
            let presentNames = Set(items[index].volumes.map { $0.displayFileName.lowercased() })
            let missing = inspection.volumeNames
                .map { ($0 as NSString).lastPathComponent }
                .filter { !presentNames.contains($0.lowercased()) }

            if !missing.isEmpty {
                items[index].missingVolumes = missing
                items[index].status = .failed(.missingVolumes(missing))
            }

        case let .failure(error):
            AppLog.inspection.error("\(error.technicianMessage, privacy: .public)")
            switch error {
            case .cancelled:
                items[index].status = items[index].inspection == nil ? .notInspected : .inspected
            case .passwordRequired, .incorrectPassword:
                items[index].status = .failed(error)
            default:
                items[index].status = .failed(error)
            }
        }
    }

    // MARK: - Lookup and lifecycle

    /// Awaits every inspection currently running. Used by tests and by callers
    /// that need a settled state (the UI is driven by observation instead).
    func waitForInspections() async {
        let running = Array(tasks.values)
        for task in running {
            await task.value
        }
    }

    func item(id: UUID) -> Item? {
        items.first { $0.id == id }
    }

    func index(of id: UUID) -> Int? {
        items.firstIndex { $0.id == id }
    }

    func removeAll() {
        for task in tasks.values { task.cancel() }
        tasks.removeAll()

        for url in securityScopedURLs {
            url.stopAccessingSecurityScopedResource()
        }
        securityScopedURLs.removeAll()
        items.removeAll()
    }

    /// Keeps the sandbox extension alive for the session, not just the picker call.
    private func beginSecurityScopedAccess(for url: URL) {
        guard !securityScopedURLs.contains(url) else { return }
        if url.startAccessingSecurityScopedResource() {
            securityScopedURLs.insert(url)
        }
    }
}
