import XCTest

/// End-to-end tests for the inspection pipeline: the app launches with fixture
/// archives, inspects them with the real `lsar`, and the explorer is driven.
final class ArchiveExplorerUITests: XCTestCase {
    /// 336-byte RAR 2.0 archive (testdir/test.txt, testdir, testemptydir, testlink).
    private static let sampleArchiveBase64 = """
    UmFyIRoHAM+QcwAADQAAAAAAAACEUnQgkDIAFAAAABQAAAADQqLIvrd22j4UMAgApIEAAHRlc3QudHh0gAi3dto+t3baPnRlc3QgdGV4dCBkb2N1bWVudA0KnS90IJAyAAgAAAAIAAAAA3tEybbRTNg+FDAIAP+hAAB0ZXN0bGlua8AI0UzYPlBf2j50ZXN0LnR4dM3gdCCQOgAUAAAAFAAAAANCosi+Y3faPhQwEACkgQAAdGVzdGRpclx0ZXN0LnR4dMDMY3faPmN32j50ZXN0IHRleHQgZG9jdW1lbnQNCqHIdOCQMQAAAAAAAAAAAAMAAAAAY3faPhQwBwDtQQAAdGVzdGRpcsDMY3faPmR32j7m53TgkDYAAAAAAAAAAAADAAAAAJ2r1T4UMAwA7UEAAHRlc3RlbXB0eWRpcoDMnavVPsVd2j7EPXsAQAcA
    """

    /// 460-byte header-encrypted RAR archive (file names are encrypted).
    private static let encryptedArchiveBase64 = """
    UmFyIRoHAM6Zc4AADQAAAAAAAAAAAAAAAAAAAHQLhjMoMLWHQDJeY20c4vaKVtHClR72L6r0d23BE5Sd3EMg5SU6+Cs/bn2n8KU9GCWixDfgW04TYlx8Y8UNczV1XqthmOHsTsvvjtW98xWQjVRzOJ+HWtvn/yck3YlnIAAAAAAAAAAAIiMI9vV7WRujtH8xZ7GclVkWmWAf3pADNOI9qf3+jZB1NVv+SdHwLVrIlk7apU0dQP6o2x7mYowi6cL3hOK0VcyErLYGPvy/8iuY2V22t9CVmaEU5a8qyMJMF9MRyb6eAAAAAAAAAADKiQEJRlpi77vZY9M4Qk0eoAuLGKOuuwrB9R4qDIhm/0mWQmlTBsQOR0LdpcH476QamST1/7WzOpa6uxO8go689GQsPwazhEaM5c+UOhB8zikXurV72lPZEZrPuSA7X90AAAAAAAAAAO8E6Tfe/6OTKeWcRSFXURfW/OPhBa4hBwCiQwzVVeLFqJNoEQ0BPPeEH9HN1f/Cvduf/azulc+VU6TP7YMt+mfWTWJ4v1uszUg88ugRqD6P2fqc/4zejuhSRMcxbcbj7gAAAAAAAAAA8J9Fd+s8JNpIkqv+eRXXow==
    """

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Tests

    @MainActor
    func testDisplaysArchiveTreeAndEntryDetails() throws {
        let archive = try makeArchive(named: "sample.rar", base64: Self.sampleArchiveBase64)
        let app = launchApp(withArchives: [archive])
        openExplorer(in: app, waitingFor: "sample.rar")

        let fileRow = treeRow(in: app, path: "testdir/test.txt")
        XCTAssertTrue(fileRow.waitForExistence(timeout: 30), "Archive contents were not inspected")

        fileRow.click()

        XCTAssertTrue(app.staticTexts["PATH"].waitForExistence(timeout: 10), "Details inspector did not show the path")
        XCTAssertTrue(app.staticTexts["testdir/test.txt"].exists)
        XCTAssertTrue(app.staticTexts["COMPRESSED"].exists)
        XCTAssertTrue(app.staticTexts["MODIFIED"].exists)
    }

    @MainActor
    func testExpandsAndCollapsesFolders() throws {
        let archive = try makeArchive(named: "sample.rar", base64: Self.sampleArchiveBase64)
        let app = launchApp(withArchives: [archive])
        openExplorer(in: app, waitingFor: "sample.rar")

        let fileRow = treeRow(in: app, path: "testdir/test.txt")
        XCTAssertTrue(fileRow.waitForExistence(timeout: 30))

        let toggle = app.buttons["tree.toggle.testdir"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.click()
        XCTAssertFalse(treeRow(in: app, path: "testdir/test.txt").waitForExistence(timeout: 1), "Collapse did not hide children")

        app.buttons["tree.toggle.testdir"].click()
        XCTAssertTrue(treeRow(in: app, path: "testdir/test.txt").waitForExistence(timeout: 5), "Expand did not reveal children")
    }

    @MainActor
    func testSearchFiltersEntries() throws {
        let archive = try makeArchive(named: "sample.rar", base64: Self.sampleArchiveBase64)
        let app = launchApp(withArchives: [archive])
        openExplorer(in: app, waitingFor: "sample.rar")

        let search = app.textFields["explorer.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 30))
        search.click()
        search.typeText("testlink")

        XCTAssertTrue(treeRow(in: app, path: "testlink").waitForExistence(timeout: 10))
        XCTAssertFalse(treeRow(in: app, path: "testemptydir").waitForExistence(timeout: 1))
    }

    @MainActor
    func testShowsInspectionFailure() throws {
        let archive = try makeUnreadableArchive(named: "broken.rar")
        let app = launchApp(withArchives: [archive])
        openExplorer(in: app, waitingFor: "broken.rar")

        XCTAssertTrue(
            app.staticTexts["This archive format is not supported."].waitForExistence(timeout: 30),
            "A non-archive file should surface a typed error"
        )
    }

    @MainActor
    func testPromptsForPasswordOnEncryptedArchive() throws {
        let archive = try makeArchive(named: "locked.rar", base64: Self.encryptedArchiveBase64)
        let app = launchApp(withArchives: [archive])
        openExplorer(in: app, waitingFor: "locked.rar")

        let enterPassword = app.buttons["explorer.enterPassword"]
        XCTAssertTrue(enterPassword.waitForExistence(timeout: 30), "Password-protected archive was not detected")
        enterPassword.click()

        let field = app.secureTextFields["password.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.click()
        field.typeText("not-the-password")
        app.buttons["password.submit"].click()

        XCTAssertTrue(
            app.staticTexts["password.error"].waitForExistence(timeout: 30),
            "A rejected password should re-present the prompt with an error"
        )
    }

    // MARK: - Helpers

    @MainActor
    private func launchApp(withArchives archives: [URL]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["RARSTUDIO_UITEST_ARCHIVES"] = archives.map(\.path).joined(separator: "\n")
        app.launch()
        return app
    }

    @MainActor
    private func openExplorer(in app: XCUIApplication, waitingFor archiveName: String) {
        app.buttons["sidebar.explorer"].click()
        XCTAssertTrue(app.staticTexts[archiveName].waitForExistence(timeout: 30), "Imported archive is missing from the explorer")
    }

    @MainActor
    private func treeRow(in app: XCUIApplication, path: String) -> XCUIElement {
        app.descendants(matching: .any)["tree.row.\(path)"]
    }

    private func makeTemporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("rarstudio-uitests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func makeArchive(named name: String, base64: String) throws -> URL {
        let data = try XCTUnwrap(Data(base64Encoded: base64), "Invalid fixture base64")
        let directory = try makeTemporaryDirectory()
        let url = directory.appendingPathComponent(name)
        try data.write(to: url)
        return url
    }

    private func makeUnreadableArchive(named name: String) throws -> URL {
        let directory = try makeTemporaryDirectory()
        let url = directory.appendingPathComponent(name)
        try Data("this is not a rar archive".utf8).write(to: url)
        return url
    }
}
