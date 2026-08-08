import XCTest

final class SolitaireGameUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // 使用默认配置启动，避免真机上已保存的设置影响测试结果
        app.launchArguments = ["--ui-testing"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    func testLaunchShowsGameBoard() throws {
        XCTAssertTrue(app.navigationBars["纸牌"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["stockPile"].firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)["wastePile"].firstMatch.exists)
    }

    func testDrawCardFromStockEnablesUndo() throws {
        let undoButton = app.buttons["undoButton"]
        XCTAssertTrue(undoButton.waitForExistence(timeout: 10))
        XCTAssertFalse(undoButton.isEnabled, "新游戏开始时撤销应不可用")

        let stock = app.descendants(matching: .any)["stockPile"].firstMatch
        XCTAssertTrue(stock.exists)
        stock.tap()

        let enabled = NSPredicate(format: "isEnabled == true")
        let expectation = XCTNSPredicateExpectation(predicate: enabled, object: undoButton)
        wait(for: [expectation], timeout: 5)
    }

    func testToolbarButtonsExist() throws {
        XCTAssertTrue(app.buttons["undoButton"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["autoCompleteButton"].exists)
        XCTAssertTrue(app.buttons["newGameButton"].exists)
    }

    func testTabNavigationToStatisticsAndSettings() throws {
        let statsTab = app.tabBars.buttons["统计"]
        XCTAssertTrue(statsTab.waitForExistence(timeout: 10))
        statsTab.tap()
        XCTAssertTrue(app.staticTexts["总场次"].waitForExistence(timeout: 5))

        let settingsTab = app.tabBars.buttons["设置"]
        settingsTab.tap()
        XCTAssertTrue(app.switches["启用撤销"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.switches["动画效果"].exists)
    }
}
