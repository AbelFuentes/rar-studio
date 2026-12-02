import Foundation
import Testing
@testable import RARStudio

@Suite("DashboardViewModel")
@MainActor
struct DashboardViewModelTests {
    @Test("Starts empty")
    func startsEmpty() {
        let viewModel = DashboardViewModel(picker: StubArchivePicker())

        #expect(viewModel.archives.isEmpty)
        #expect(viewModel.statistics == .empty)
        #expect(viewModel.isSelectingArchives == false)
    }

    @Test("Adds the archives returned by the picker")
    func addsPickedArchives() async {
        let picker = StubArchivePicker(urls: [URL(fileURLWithPath: "/tmp/Photos.rar")])
        let viewModel = DashboardViewModel(picker: picker)

        await viewModel.selectArchives()

        #expect(viewModel.archives.count == 1)
        #expect(viewModel.archives.first?.url.lastPathComponent == "Photos.rar")
        #expect(viewModel.statistics.totalArchives == 1)
    }

    @Test("Ignores archives that were already added")
    func ignoresDuplicateArchives() async {
        let url = URL(fileURLWithPath: "/tmp/Photos.rar")
        let viewModel = DashboardViewModel(picker: StubArchivePicker(urls: [url]))

        await viewModel.selectArchives()
        await viewModel.selectArchives()

        #expect(viewModel.archives.count == 1)
    }

    @Test("Ignores a cancelled selection")
    func ignoresCancelledSelection() async {
        let viewModel = DashboardViewModel(picker: StubArchivePicker(urls: []))

        await viewModel.selectArchives()

        #expect(viewModel.archives.isEmpty)
        #expect(viewModel.isSelectingArchives == false)
    }

    @Test("Reports pending tasks as zero until extraction exists")
    func statisticsStayAtZeroForExtraction() {
        let viewModel = DashboardViewModel(picker: StubArchivePicker())

        viewModel.addArchives(at: [URL(fileURLWithPath: "/tmp/Photos.rar")])

        #expect(viewModel.statistics.completedExtractions == 0)
        #expect(viewModel.statistics.pendingTasks == 0)
    }

    @Test("Clears the session archives")
    func clearsArchives() {
        let viewModel = DashboardViewModel(picker: StubArchivePicker())
        viewModel.addArchives(at: [URL(fileURLWithPath: "/tmp/Photos.rar")])

        viewModel.clearArchives()

        #expect(viewModel.archives.isEmpty)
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
