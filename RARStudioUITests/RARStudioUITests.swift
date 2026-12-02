import XCTest

final class RARStudioUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testDashboardShowsInitialShell() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["Welcome to RAR Studio"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["Drop your RAR archives here"].exists)
        XCTAssertTrue(app.buttons["dashboard.import"].exists)
        XCTAssertTrue(app.buttons["dashboard.browse"].exists)
    }

    @MainActor
    func testSidebarNavigatesBetweenDestinations() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["Welcome to RAR Studio"].waitForExistence(timeout: 30))

        for identifier in ["explorer", "extraction", "history", "settings", "dashboard"] {
            let item = app.buttons["sidebar.\(identifier)"]
            XCTAssertTrue(item.waitForExistence(timeout: 5), "Missing sidebar item \(identifier)")
            item.click()
        }

        XCTAssertTrue(app.staticTexts["Welcome to RAR Studio"].waitForExistence(timeout: 5))
    }
}
