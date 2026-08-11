import XCTest

final class PocketLedgerUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false

        app = XCUIApplication()

        if app.state != .notRunning {
            app.terminate()
        }

        app.launchArguments = ["--ui-testing"]
        app.launch()

        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: 10),
            "PocketLedger did not reach the foreground"
        )
    }
    
    override func tearDown() {
        if app.state != .notRunning {
            app.terminate()
        }

        app = nil
    }

    func testAddsAnExpenseManually() {
        app.buttons["expense.add.button"].tap()
        let merchant = app.textFields["expense.editor.merchant"]
        XCTAssertTrue(merchant.waitForExistence(timeout: 3))
        merchant.tap()
        merchant.typeText("Interview Cafe")
        let amount = app.textFields["expense.editor.amount"]
        amount.tap()
        amount.typeText("900")
        app.buttons["expense.editor.save"].tap()

        XCTAssertTrue(app.staticTexts["Interview Cafe"].waitForExistence(timeout: 3))
    }

    func testReviewsSimulatorReceiptBeforeSaving() {
        app.buttons["receipt.scan.button"].tap()
        XCTAssertTrue(app.buttons["receipt.sample.button"].waitForExistence(timeout: 3))
        app.buttons["receipt.sample.button"].tap()

        let merchant = app.textFields["expense.editor.merchant"]
        XCTAssertTrue(merchant.waitForExistence(timeout: 3))
        XCTAssertEqual(merchant.value as? String, "SHIBUYA MARKET")
        app.buttons["expense.editor.save"].tap()

        XCTAssertTrue(app.staticTexts["SHIBUYA MARKET"].waitForExistence(timeout: 3))
    }

    func testShoppingSessionUpdatesLiveBudgetState() {
        app.tabBars.buttons["Shopping"].tap()
        app.buttons["shopping.start.button"].tap()
        XCTAssertTrue(app.buttons["shopping.add.500"].waitForExistence(timeout: 3))
        app.buttons["shopping.add.500"].tap()

        XCTAssertTrue(app.staticTexts["shopping.total"].label.contains("500"))
    }
}
