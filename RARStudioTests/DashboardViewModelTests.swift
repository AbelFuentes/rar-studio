import Foundation
import Testing
@testable import RARStudio

@Suite("DashboardViewModel")
@MainActor
struct DashboardViewModelTests {
    private func makeViewModel(
        picker: StubArchivePicker = StubArchivePicker()
    ) -> DashboardViewModel {
        DashboardViewModel(
            picker: picker,
            library: ArchiveLibrary(inspector: StubInspector())
        )
    }

    @Test("Starts empty")
    func startsEmpty() {
        let viewModel = makeViewModel()

        #expect(viewModel.archives.isEmpty)
        #expect(viewModel.statistics == .empty)
        #expect(viewModel.isSelectingArchives == false)
    }

    @Test("Adds the archives returned by the picker")
    func addsPickedArchives() async {
        let picker = StubArchivePicker(urls: [URL(fileURLWithPath: "/tmp/Photos.rar")])
        let viewModel = makeViewModel(picker: picker)

        await viewModel.selectArchives()

        #expect(viewModel.archives.count == 1)
        #expect(viewModel.archives.first?.url.lastPathComponent == "Photos.rar")
        #expect(viewModel.statistics.totalArchives == 1)
    }

    @Test("Ignores archives that were already added")
    func ignoresDuplicateArchives() async {
        let url = URL(fileURLWithPath: "/tmp/Photos.rar")
        let viewModel = makeViewModel(picker: StubArchivePicker(urls: [url]))

        await viewModel.selectArchives()
        await viewModel.selectArchives()

        #expect(viewModel.archives.count == 1)
    }

    @Test("Ignores a cancelled selection")
    func ignoresCancelledSelection() async {
        let viewModel = makeViewModel(picker: StubArchivePicker(urls: []))

        await viewModel.selectArchives()

        #expect(viewModel.archives.isEmpty)
        #expect(viewModel.isSelectingArchives == false)
    }

    @Test("Reports pending tasks as zero until extraction exists")
    func statisticsStayAtZeroForExtraction() {
        let viewModel = makeViewModel()

        viewModel.addArchives(at: [URL(fileURLWithPath: "/tmp/Photos.rar")])

        #expect(viewModel.statistics.completedExtractions == 0)
        #expect(viewModel.statistics.pendingTasks == 0)
        #expect(viewModel.statistics.totalArchives == 1)
    }

    @Test("Clears the session archives")
    func clearsArchives() {
        let viewModel = makeViewModel()
        viewModel.addArchives(at: [URL(fileURLWithPath: "/tmp/Photos.rar")])

        viewModel.clearArchives()

        #expect(viewModel.archives.isEmpty)
    }

    @Test("Exposes inspection status for imported archives")
    func exposesInspectionStatus() async {
        let viewModel = makeViewModel()
        viewModel.addArchives(at: [URL(fileURLWithPath: "/tmp/Photos.rar")])

        await viewModel.library.waitForInspections()

        #expect(viewModel.items.first?.status == .inspected)
    }
}

/// Test double for `ArchiveSelectionProviding`.
private struct StubArchivePicker: ArchiveSelectionProviding {
    var urls: [URL] = []

    @MainActor
    func selectArchives() async -> [URL] {
        urls
    }
}
