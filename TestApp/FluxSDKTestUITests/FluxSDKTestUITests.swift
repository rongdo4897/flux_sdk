import XCTest

final class FluxSDKTestUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments.append("--uitesting")
        app.launch()
    }

    private var catalog: XCUIElement {
        app.tables["catalog.table"]
    }

    private func openCatalogRow(_ id: String) {
        XCTAssertTrue(catalog.waitForExistence(timeout: 8))
        let cell = catalog.cells[id]
        if !cell.exists {
            for _ in 0..<6 {
                catalog.swipeUp()
                if cell.exists { break }
            }
        }
        XCTAssertTrue(cell.waitForExistence(timeout: 5), "Missing catalog row \(id)")
        cell.tap()
    }

    func testCatalogShowsAllDemoRows() {
        XCTAssertTrue(catalog.waitForExistence(timeout: 8))
        XCTAssertTrue(app.navigationBars["FluxSDK Test"].exists)

        let rows = [
            "catalog.row.feedUIKit", "catalog.row.feedSwiftUI",
            "catalog.row.counterUIKit", "catalog.row.counterSwiftUI",
            "catalog.row.formUIKit", "catalog.row.formSwiftUI",
            "catalog.row.loginUIKit", "catalog.row.loginSwiftUI",
            "catalog.row.searchUIKit", "catalog.row.searchSwiftUI",
            "catalog.row.todoUIKit", "catalog.row.todoSwiftUI",
            "catalog.row.settingsUIKit", "catalog.row.settingsSwiftUI",
            "catalog.row.wizardUIKit", "catalog.row.wizardSwiftUI",
        ]
        for row in rows {
            let cell = catalog.cells[row]
            if !cell.exists {
                catalog.swipeUp()
            }
            XCTAssertTrue(cell.waitForExistence(timeout: 2), "Missing \(row)")
        }
    }

    func testOpenUIKitCounterAndIncrement() {
        openCatalogRow("catalog.row.counterUIKit")
        let root = app.otherElements["counter.uikit.root"]
        XCTAssertTrue(root.waitForExistence(timeout: 5))
        let value = app.staticTexts["counter.uikit.value"]
        XCTAssertTrue(value.waitForExistence(timeout: 2))
        XCTAssertEqual(value.label, "0")
        app.buttons["counter.uikit.increment"].tap()
        expectation(for: NSPredicate(format: "label == %@", "1"), evaluatedWith: value)
        waitForExpectations(timeout: 3)
    }

    func testOpenUIKitFormValidationAndSubmit() {
        openCatalogRow("catalog.row.formUIKit")
        XCTAssertTrue(app.otherElements["form.uikit.root"].waitForExistence(timeout: 5))
        let title = app.textFields["form.uikit.title"]
        title.tap()
        title.typeText("Hello Flux")
        app.buttons["form.uikit.submit"].tap()
        let success = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Đã gửi")).firstMatch
        XCTAssertTrue(success.waitForExistence(timeout: 5))
    }

    func testOpenUIKitFeedLoadsList() {
        openCatalogRow("catalog.row.feedUIKit")
        XCTAssertTrue(app.navigationBars["UIKit Feed"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Mục #1"].waitForExistence(timeout: 8))
    }

    func testOpenUIKitLoginSuccessPath() {
        openCatalogRow("catalog.row.loginUIKit")
        XCTAssertTrue(app.otherElements["login.uikit.root"].waitForExistence(timeout: 5))

        let user = app.textFields["login.uikit.username"]
        let pass = app.secureTextFields["login.uikit.password"]
        user.tap()
        user.typeText("qa")
        UIPasteboard.general.string = "secret"
        pass.tap()
        pass.press(forDuration: 1.0)
        let paste = app.menuItems["Paste"]
        if paste.waitForExistence(timeout: 2) {
            paste.tap()
        } else {
            pass.typeText("secret")
        }

        let submit = app.buttons["login.uikit.submit"]
        expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: submit)
        waitForExpectations(timeout: 3)
        submit.tap()

        let toast = app.alerts.firstMatch
        let status = app.staticTexts["login.uikit.status"]
        let ok = toast.waitForExistence(timeout: 5)
            || status.waitForExistence(timeout: 5)
        XCTAssertTrue(ok)
    }

    func testOpenUIKitSearchFilters() {
        openCatalogRow("catalog.row.searchUIKit")
        XCTAssertTrue(app.otherElements["search.uikit.root"].waitForExistence(timeout: 5))
        let query = app.textFields["search.uikit.query"]
        query.tap()
        query.typeText("login")
        XCTAssertTrue(app.staticTexts["Login Auth"].waitForExistence(timeout: 5))
    }

    func testOpenSwiftUICounter() {
        openCatalogRow("catalog.row.counterSwiftUI")
        XCTAssertTrue(app.navigationBars["SwiftUI Counter"].waitForExistence(timeout: 5))
        let value = app.staticTexts["counter.swiftui.value"]
        XCTAssertTrue(value.waitForExistence(timeout: 3))
        app.buttons["counter.swiftui.increment"].tap()
        expectation(for: NSPredicate(format: "label == %@", "1"), evaluatedWith: value)
        waitForExpectations(timeout: 3)
    }

    func testOpenUIKitTodoAddItem() {
        openCatalogRow("catalog.row.todoUIKit")
        XCTAssertTrue(app.otherElements["todo.uikit.root"].waitForExistence(timeout: 5))
        let draft = app.textFields["todo.uikit.draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 3))
        draft.tap()
        draft.typeText("UI Test Task")

        let add = app.buttons["todo.uikit.add"]
        expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: add)
        waitForExpectations(timeout: 3)
        add.tap()

        let message = app.staticTexts["todo.uikit.message"]
        let row = app.staticTexts["UI Test Task"]
        let ok = row.waitForExistence(timeout: 5)
            || (message.waitForExistence(timeout: 3) && message.label.contains("Đã thêm"))
        XCTAssertTrue(ok, "Todo item not added. message=\(message.label)")
    }

    func testOpenUIKitWizardHappyPath() {
        openCatalogRow("catalog.row.wizardUIKit")
        XCTAssertTrue(app.otherElements["wizard.uikit.root"].waitForExistence(timeout: 5))

        let name = app.textFields["wizard.uikit.name"]
        name.tap()
        name.typeText("Ken")
        app.buttons["wizard.uikit.next"].tap()

        let email = app.textFields["wizard.uikit.email"]
        XCTAssertTrue(email.waitForExistence(timeout: 3))
        email.tap()
        email.typeText("ken@example.com")
        app.buttons["wizard.uikit.next"].tap()

        let terms = app.switches["wizard.uikit.terms"]
        XCTAssertTrue(terms.waitForExistence(timeout: 3))
        if terms.value as? String != "1" {
            terms.tap()
        }
        app.buttons["wizard.uikit.finish"].tap()
        XCTAssertTrue(app.staticTexts["wizard.uikit.finished"].waitForExistence(timeout: 5))
    }

    func testOpenUIKitSettingsToggle() {
        openCatalogRow("catalog.row.settingsUIKit")
        XCTAssertTrue(app.otherElements["settings.uikit.root"].waitForExistence(timeout: 5))
        let noti = app.switches["settings.uikit.notifications"]
        XCTAssertTrue(noti.waitForExistence(timeout: 3))
        noti.tap()
        app.buttons["settings.uikit.reset"].tap()
        XCTAssertTrue(app.staticTexts["settings.uikit.summary"].waitForExistence(timeout: 3))
    }

    // MARK: - SwiftUI smoke (open each remaining SwiftUI demo)

    func testOpenSwiftUIFeed() {
        openCatalogRow("catalog.row.feedSwiftUI")
        XCTAssertTrue(app.navigationBars["SwiftUI Feed"].waitForExistence(timeout: 5))
    }

    func testOpenSwiftUIForm() {
        openCatalogRow("catalog.row.formSwiftUI")
        XCTAssertTrue(app.navigationBars["SwiftUI Form"].waitForExistence(timeout: 5))
    }

    func testOpenSwiftUILogin() {
        openCatalogRow("catalog.row.loginSwiftUI")
        XCTAssertTrue(app.navigationBars["SwiftUI Login"].waitForExistence(timeout: 5))
    }

    func testOpenSwiftUISearch() {
        openCatalogRow("catalog.row.searchSwiftUI")
        XCTAssertTrue(app.navigationBars["SwiftUI Search"].waitForExistence(timeout: 5))
    }

    func testOpenSwiftUITodo() {
        openCatalogRow("catalog.row.todoSwiftUI")
        XCTAssertTrue(app.navigationBars["SwiftUI Todo"].waitForExistence(timeout: 5))
    }

    func testOpenSwiftUISettings() {
        openCatalogRow("catalog.row.settingsSwiftUI")
        XCTAssertTrue(app.navigationBars["SwiftUI Settings"].waitForExistence(timeout: 5))
    }

    func testOpenSwiftUIWizard() {
        openCatalogRow("catalog.row.wizardSwiftUI")
        XCTAssertTrue(app.navigationBars["SwiftUI Wizard"].waitForExistence(timeout: 5))
    }
}
