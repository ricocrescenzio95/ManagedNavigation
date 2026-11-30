import XCTest

/// Views pushed on a `ManagedNavigationStack` must see the same navigators as its root: the
/// stack's own navigator, registered exactly once.
final class NavigatorInheritanceUITests: XCTestCase {
  var app: XCUIApplication!

  override func setUp() {
    continueAfterFailure = false
    app = XCUIApplication()
    app.launch()
  }

  private func openTab(_ name: String) {
    #if os(macOS)
    app.radioButtons[name].tap()
    #else
    app.tabBars.buttons[name].tap()
    #endif
  }

  private func value(_ identifier: String) -> String {
    let element = app.staticTexts[identifier]
    XCTAssertTrue(element.waitForExistence(timeout: 5), "\(identifier) should be visible")
    return element.label
  }

  private func assertSeesStack(_ stackID: String, at level: Int, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(value("probe-navigator-\(level)"), stackID, "navigator, level \(level)", file: file, line: line)
    XCTAssertEqual(value("probe-nearest-stack-\(level)"), stackID, "nearestStack, level \(level)", file: file, line: line)
    // One registration per container: registering twice would double every positional lookup.
    XCTAssertEqual(value("probe-count-\(level)"), "1", "navigators.count, level \(level)", file: file, line: line)
    XCTAssertEqual(value("probe-stack-count-\(level)"), "1", "stack count, level \(level)", file: file, line: line)
  }

  private func pushThroughNavigators(from level: Int) {
    let button = app.buttons["probe-push-\(level)"]
    XCTAssertTrue(button.waitForExistence(timeout: 5))
    button.tap()
    #if os(macOS)
    XCTAssertTrue(app.staticTexts["Probe \(level + 1)"].waitForExistence(timeout: 5), "Level \(level + 1) should be pushed")
    #else
    XCTAssertTrue(app.navigationBars["Probe \(level + 1)"].waitForExistence(timeout: 5), "Level \(level + 1) should be pushed")
    #endif
  }

  private func runScenario(tab: String, stackID: String) {
    openTab(tab)
    assertSeesStack(stackID, at: 0)

    pushThroughNavigators(from: 0)
    assertSeesStack(stackID, at: 1)

    pushThroughNavigators(from: 1)
    assertSeesStack(stackID, at: 2)

    // Popping through `navigators` works from a pushed view too.
    app.buttons["probe-pop-2"].tap()
    #if !os(macOS)
    XCTAssertTrue(app.navigationBars["Probe 1"].waitForExistence(timeout: 5))
    #endif
    assertSeesStack(stackID, at: 1)
  }

  func testPushedViewsSeeTheStackNavigator_destinationsAroundRoot() {
    runScenario(tab: "Probe Outer", stackID: "probe-outer")
  }

  func testPushedViewsSeeTheStackNavigator_destinationsInsideRootBody() {
    runScenario(tab: "Probe Inner", stackID: "probe-inner")
  }
}
