import OpenCineAppUITesting
import XCTest

/// Runs the production stage on simulator or an opt-in physical review device.
/// The DEBUG fixture has no camera transports or saved-camera writes.
final class MultiviewUIFlowTests: SharedAppUITestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["OPV_UI_REVIEW_MULTIVIEW"] = "1"
    }

    /// Rotation settles on the stage's display control.
    private var display: XCUIElement { app.buttons["multiview.display"] }

    override func tearDown() {
        app.terminate()
        XCUIDevice.shared.orientation = .portrait
    }

    func testLayoutsSelectionAndSystemControlsAcrossOrientations() {
        app.launch()
        var landscapeMain: CGRect?
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .landscapeRight] {
            rotate(orientation, settling: display)
            let record = app.buttons["multiview.recordAll"]
            let display = app.buttons["multiview.display"]
            XCTAssertTrue(display.waitForExistence(timeout: 10))
            let recordFrame = record.frame
            let displayFrame = display.frame
            // LAYOUT opens the picker; its value is the layout shown.
            for (key, expected) in [("grid", "2 × 2"), ("centerStage", "Center stage")] {
                let layout = revealToolbarButton("multiview.layout")
                layout.tap()
                let choice = app.buttons["multiview.layout.\(key)"]
                XCTAssertTrue(choice.waitForExistence(timeout: 5))
                choice.tap()
                XCTAssertFalse(choice.exists, "the picker closes on a choice")
                XCTAssertEqual(layout.value as? String, expected)
                XCTAssertEqual(record.frame, recordFrame)
                // Landscape Center stage keeps the far right for the strip: DISP leaves Live
                // View's slot above Record for the one left of it, and returns in Grid.
                if orientation == .portrait || expected == "Center stage" {
                    XCTAssertEqual(display.frame, displayFrame)
                }
                XCTAssertEqual(app.buttons.matching(identifier: "multiview.add").count, 1)
                let tile = app.buttons["multiview.tile.1"]
                XCTAssertTrue(tile.isHittable)
                tile.tap()
                expectation(
                    for: NSPredicate(format: "value BEGINSWITH %@", "Selected"), evaluatedWith: tile
                )
                waitForExpectations(timeout: 3)
                XCTAssertEqual(layout.value as? String, expected)
                XCTAssertTrue(app.buttons["multiview.options.1"].isHittable)
                let close = app.buttons["multiview.close"].frame
                let network = app.buttons["multiview.network"].frame
                if orientation == .portrait {
                    XCTAssertLessThan(display.frame.midX, record.frame.midX)
                    XCTAssertEqual(display.frame.midY, record.frame.midY, accuracy: 1)
                    if expected == "Center stage" {
                        XCTAssertGreaterThanOrEqual(layout.frame.minY, tile.frame.maxY)
                    }
                } else {
                    if key == "grid" {
                        XCTAssertEqual(display.frame.midX, record.frame.midX, accuracy: 1)
                        XCTAssertLessThan(display.frame.maxY, record.frame.minY)
                    } else {
                        XCTAssertEqual(display.frame.midY, record.frame.midY, accuracy: 1)
                        XCTAssertLessThan(display.frame.maxX, record.frame.minX)
                    }
                    XCTAssertEqual(tile.frame.minY, close.minY, accuracy: 0.5)
                    // Landscape keeps Wi-Fi under Exit in both arrangements.
                    XCTAssertEqual(network.midX, close.midX, accuracy: 0.5)
                    XCTAssertEqual(network.minY, close.maxY + 8, accuracy: 0.5)
                    if expected == "Center stage" {
                        let strip = app.scrollViews["multiview.secondaryStrip"]
                        XCTAssertTrue(strip.exists)
                        XCTAssertGreaterThan(strip.frame.minX, tile.frame.maxX)
                        XCTAssertLessThanOrEqual(strip.frame.maxY, display.frame.minY - 7)
                        if let previous = landscapeMain {
                            XCTAssertEqual(tile.frame.minX, previous.minX, accuracy: 0.5)
                            XCTAssertEqual(tile.frame.width, previous.width, accuracy: 0.5)
                            XCTAssertEqual(tile.frame.height, previous.height, accuracy: 0.5)
                        }
                        landscapeMain = tile.frame
                    }
                }
                capture("multiview-\(key == "grid" ? "Grid" : expected)-\(orientation.rawValue)")
            }
            display.tap()
            XCTAssertEqual(display.value as? String, "Clean")
            XCTAssertFalse(app.buttons["multiview.layout"].exists)
            XCTAssertFalse(app.buttons["multiview.options.1"].exists)
            XCTAssertFalse(app.buttons["multiview.add"].exists)
            XCTAssertEqual(record.frame, recordFrame)
            XCTAssertEqual(display.frame, displayFrame)
            capture("multiview-clean-\(orientation.rawValue)")
            display.tap()
        }
    }

    /// Hold and drag reorders tiles inside the strip that a swipe scrolls.
    func testHoldAndDragTradesPlacesInTheStrip() {
        app.launchEnvironment["OPV_UI_REVIEW_MULTIVIEW_COUNT"] = "4"
        app.launch()
        rotate(.landscapeLeft, settling: display)
        let dragged = app.buttons["multiview.tile.1"]
        let other = app.buttons["multiview.tile.2"]
        XCTAssertTrue(dragged.waitForExistence(timeout: 10))
        let start = dragged.frame
        let target = other.frame
        // The second drag puts the saved order back.
        for (from, to) in [(start, target), (target, start)] {
            dragged.press(forDuration: 0.8, thenDragTo: other)
            expectation(
                for: NSPredicate { _, _ in abs(dragged.frame.minY - to.minY) < 1 }, evaluatedWith: dragged)
            waitForExpectations(timeout: 5)
            XCTAssertEqual(other.frame.minY, from.minY, accuracy: 1)
        }
    }

    func testFocusedStripScrollsAndPromotesCameraWithoutMovingSystemControls() {
        app.launchEnvironment["OPV_UI_REVIEW_MULTIVIEW_COUNT"] = "4"
        app.launch()
        rotate(.landscapeLeft, settling: display)
        let strip = app.scrollViews["multiview.secondaryStrip"]
        XCTAssertTrue(strip.waitForExistence(timeout: 10))
        let record = app.buttons["multiview.recordAll"].frame
        let display = app.buttons["multiview.display"].frame
        let first = app.buttons["multiview.tile.1"].frame
        strip.swipeUp()
        XCTAssertLessThan(app.buttons["multiview.tile.1"].frame.minY, first.minY)
        let last = app.buttons["multiview.tile.3"]
        XCTAssertTrue(last.isHittable)
        capture("multiview-strip-scrolled")
        last.tap()
        expectation(
            for: NSPredicate(format: "value BEGINSWITH %@", "Selected"), evaluatedWith: last)
        waitForExpectations(timeout: 3)
        XCTAssertGreaterThan(last.frame.width, strip.frame.width * 2)
        XCTAssertEqual(app.buttons["multiview.recordAll"].frame, record)
        XCTAssertEqual(app.buttons["multiview.display"].frame, display)
        capture("multiview-strip-promoted")
    }

    func testOptionsKeepUnavailableHardwareActionsDisabledAndOneAddSlot() {
        app.launchEnvironment["OPV_UI_REVIEW_MULTIVIEW_COUNT"] = "1"
        app.launch()
        let options = app.buttons["multiview.options.0"]
        XCTAssertTrue(options.waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(identifier: "multiview.add").count, 1)
        XCTAssertFalse(app.buttons["multiview.recordAll"].isEnabled)
        options.tap()
        XCTAssertTrue(app.buttons["Live View"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Live View"].isEnabled)
        XCTAssertFalse(app.buttons["Stop recording"].isEnabled)
        XCTAssertTrue(app.buttons["Disable Auto LUT"].isEnabled)
        capture("multiview-camera-options")
        app.buttons["monitor.capture.close"].tap()
        app.buttons["multiview.add"].tap()
        XCTAssertTrue(app.otherElements["multiview.cameraPicker"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()
        XCTAssertEqual(app.buttons.matching(identifier: "multiview.add").count, 1)
    }

    func testFloatingPanelsStayBoundedAndCameraTabsKeepStageSelection() {
        app.launch()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .landscapeRight] {
            rotate(orientation, settling: display)
            let tile = app.buttons["multiview.tile.0"]
            let originalFrame = tile.frame
            let selectedValue = tile.value as? String
            let settings = revealToolbarButton("multiview.settings")
            settings.tap()
            var panel = app.descendants(matching: .any)["multiview.settings.panel"]
            XCTAssertTrue(panel.waitForExistence(timeout: 5))
            assertSidePanel()
            XCTAssertTrue(app.buttons["multiview.settings.camera.0"].exists)
            let cameraA = app.buttons["multiview.settings.camera.0"]
            let cameraB = app.buttons["multiview.settings.camera.1"]
            XCTAssertEqual(cameraA.frame.maxX, cameraB.frame.minX, accuracy: 0.5)
            XCTAssertGreaterThanOrEqual(cameraA.frame.height, 44 - 0.001)
            XCTAssertGreaterThanOrEqual(cameraB.frame.height, 44 - 0.001)
            // Categories stack in the trailing rail, right of the controls.
            XCTAssertEqual(
                app.buttons["multiview.settings.control.iso"].frame.maxY,
                app.buttons["multiview.settings.control.shutter"].frame.minY, accuracy: 0.5)
            XCTAssertGreaterThan(
                app.buttons["multiview.settings.control.iso"].frame.minX, cameraA.frame.minX)
            app.buttons["multiview.settings.camera.1"].tap()
            XCTAssertTrue(app.buttons["multiview.settings.camera.1"].isSelected)
            XCTAssertTrue(app.buttons["multiview.settings.camera.1"].label.contains("Close-up"))
            XCTAssertTrue(
                panel.otherElements.matching(
                    NSPredicate(format: "label == %@ AND value == %@", "Value", "800")
                ).firstMatch.exists,
                "The editor displays camera B's ISO while stage A stays selected")
            XCTAssertTrue(app.buttons["multiview.settings.control.wb"].waitForExistence(timeout: 5))
            app.buttons["multiview.settings.control.wb"].tap()
            panel = app.descendants(matching: .any)["multiview.settings.panel"]
            assertSidePanel()
            XCTAssertEqual(tile.frame, originalFrame)
            XCTAssertEqual(tile.value as? String, selectedValue)
            capture("multiview-settings-\(orientation.rawValue)")
            app.buttons["monitor.capture.close"].tap()
            XCTAssertFalse(panel.exists)
            app.buttons["multiview.options.1"].tap()
            let options = app.descendants(matching: .any)["multiview.cameraOptions"]
            XCTAssertTrue(options.waitForExistence(timeout: 5))
            assertBounded(options)
            capture("multiview-options-\(orientation.rawValue)")
            app.buttons["monitor.capture.close"].tap()
            XCTAssertFalse(options.exists)
        }
    }

    /// Smaller phones keep full-size buttons in a bounded side rail; portrait Center stage shows
    /// them as a fixed column with no scroll view. Reveal the requested control without changing
    /// the native Record/DISP slots.
    private func revealToolbarButton(_ identifier: String) -> XCUIElement {
        let expand = app.buttons["multiview.toolbar.expand"]
        if expand.waitForExistence(timeout: 2) { expand.tap() }
        let button = app.buttons[identifier]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        let rail = app.scrollViews.containing(.button, identifier: identifier).firstMatch
        let recordFrame = app.buttons["multiview.recordAll"].frame
        let displayFrame = app.buttons["multiview.display"].frame
        for _ in 0..<4 {
            if button.isHittable,
                !rail.exists
                    || rail.frame.insetBy(dx: 0, dy: -paletteShortfall).contains(button.frame)
            {
                break
            }
            guard rail.exists else { break }
            if button.frame.minY < rail.frame.minY { rail.swipeDown() } else { rail.swipeUp() }
        }
        XCTAssertTrue(button.isHittable)
        XCTAssertEqual(app.buttons["multiview.recordAll"].frame, recordFrame)
        XCTAssertEqual(app.buttons["multiview.display"].frame, displayFrame)
        return button
    }

    /// The open landscape palette is two cells plus 11 pt tall (MonitorAssistPaletteLayout, as on
    /// Pocket main): 3 pt short of its rows, so the lower row overruns the rail by that much.
    private let paletteShortfall: CGFloat = 3

    /// Camera settings reuse Live View's trailing gimbal panel geometry.
    private func assertSidePanel() {
        let inspector = app.otherElements["monitor.inspector"]
        XCTAssertTrue(inspector.exists)
        XCTAssertEqual(inspector.frame.width, min(460, app.frame.width * 0.92), accuracy: 1)
        XCTAssertEqual(inspector.frame.maxX, app.frame.maxX, accuracy: 1)
    }

    private func assertBounded(_ panel: XCUIElement) {
        XCTAssertGreaterThanOrEqual(panel.frame.minX, app.frame.minX + 15)
        XCTAssertGreaterThanOrEqual(panel.frame.minY, app.frame.minY + 15)
        XCTAssertLessThanOrEqual(panel.frame.maxX, app.frame.maxX - 15)
        XCTAssertLessThanOrEqual(panel.frame.maxY, app.frame.maxY - 15)
        XCTAssertLessThanOrEqual(panel.frame.width, 560)
    }

    func testRecoveryRemainsVisibleInCleanView() {
        app.launchEnvironment["OPV_UI_REVIEW_MULTIVIEW_RECOVERY"] = "1"
        app.launch()
        let display = app.buttons["multiview.display"]
        XCTAssertTrue(display.waitForExistence(timeout: 10))
        display.tap()
        let recovery = app.buttons["Restoring picture…"]
        XCTAssertTrue(recovery.isHittable)
        capture("multiview-clean-recovery")
        recovery.tap()
        XCTAssertTrue(app.buttons["Reconnect"].waitForExistence(timeout: 5))
        // A repair that runs on and on must never lock the operator in with it.
        XCTAssertTrue(app.buttons["Reconnect"].isEnabled, "Reconnect replaces a running repair")
        XCTAssertTrue(app.buttons["Remove camera"].isEnabled, "Remove stays available during a repair")
    }
}
