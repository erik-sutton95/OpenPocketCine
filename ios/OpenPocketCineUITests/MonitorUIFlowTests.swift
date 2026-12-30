import MonitorPresentation
import OpenCineAppUITesting
import XCTest
import UIKit

/// These exercise rendered hit targets and navigation, not camera transport.
/// Optional OPV_SIM_FEED_CLIP points at private local footage for the live feed; media screens
/// stage generated clips (`ReviewClip`). Screenshots are attached to the local xcresult only.
final class MonitorUIFlowTests: SharedAppUITestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment = ReviewLaunch(screen: .live).environment
        if let clip = ProcessInfo.processInfo.environment["OPV_SIM_FEED_CLIP"] {
            app.launchEnvironment["OPV_SIM_FEED_CLIP"] = clip
        }
    }

    override func tearDown() {
        app.terminate()
        XCUIDevice.shared.orientation = .portrait
    }

    func testOrdinaryNativePreviewDoesNotApproveUnknownRecording() {
        launch(ReviewLaunch(screen: .live, commonControls: false))
        let record = app.buttons["monitor.system.record"]
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        // The control stays enabled for the Shooting mode hold, which no longer waits for the
        // recording state (OpenCine MonitorCapturePolicy, #101); a press still cannot record.
        XCTAssertEqual(record.label, "Recording state unknown")
        record.press(forDuration: 0.6)
        let mode = app.staticTexts["Shooting mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: 5), "The hold opens Shooting mode")
        XCTAssertFalse(app.buttons["Start"].exists)
        let close = app.buttons["monitor.capture.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        let closed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"), object: mode)
        XCTAssertEqual(XCTWaiter.wait(for: [closed], timeout: 5), .completed)
        record.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertFalse(app.buttons["Start"].exists)
        XCTAssertEqual(record.label, "Recording state unknown")
        capture("native-preview-recording-unknown")
    }

    func testMonitorControlsAcrossBothLandscapeOrientationsAndPortrait() {
        app.launchEnvironment["OPV_UI_REVIEW_FIT"] = "1"
        app.launch()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .landscapeRight] {
            rotate(orientation)
            let record = app.buttons["monitor.system.record"]
            XCTAssertTrue(record.waitForExistence(timeout: 10))
            XCTAssertTrue(record.isHittable)
            XCTAssertTrue(app.buttons["monitor.system.settings"].isHittable)
            XCTAssertTrue(app.buttons["monitor.system.media"].isHittable)
            XCTAssertEqual(app.buttons.matching(identifier: "monitor.capture.iso").count, 1)
            XCTAssertTrue(app.buttons["monitor.capture.iso"].isHittable)
            let buttonFrame = record.frame
            XCTAssertGreaterThanOrEqual(buttonFrame.minX, 0)
            XCTAssertLessThanOrEqual(buttonFrame.maxX, app.frame.width)
            XCTAssertLessThanOrEqual(buttonFrame.maxY, app.frame.height)
            if UIDevice.current.userInterfaceIdiom == .phone, orientation != .portrait,
                app.frame.width > 700
            {
                XCTAssertEqual(
                    app.buttons["monitor.system.settings"].frame.minY,
                    8 + app.frame.height * 0.025, accuracy: 1,
                    "Phone corner clearance must stay small and separate from iPad window exclusions"
                )
            }
            let lockFrame = app.buttons["monitor.system.lock"].frame
            let settingsFrame = app.buttons["monitor.system.settings"].frame
            XCTAssertEqual(lockFrame.width, settingsFrame.width, accuracy: 0.5)
            XCTAssertEqual(lockFrame.height, settingsFrame.height, accuracy: 0.5)
            XCTAssertEqual(lockFrame.midY, settingsFrame.midY, accuracy: 0.5)
            let format = app.buttons["monitor.capture.format"]
            let tally = app.descendants(matching: .any)["monitor.recording.readout"].firstMatch
            XCTAssertTrue(tally.exists)
            if orientation == .portrait {
                // Portrait stacks the format over its detail in one trailing column. Only its
                // invisible 44 pt target expands above the painted row; the painted tops stay
                // aligned (OpenCine MonitorScreenshotLayoutTests checks the ink).
                XCTAssertLessThanOrEqual(format.frame.minY, tally.frame.minY + 1)
                XCTAssertGreaterThanOrEqual(format.frame.height, 44 - 0.5)
            } else {
                XCTAssertEqual(format.frame.midY, tally.frame.midY, accuracy: 1)
            }
            let cameraBattery = app.descendants(matching: .any)["monitor.telemetry.camera"]
                .firstMatch
            XCTAssertTrue(cameraBattery.exists)
            // The shared gauge speaks its title as the label and the charge as the value.
            XCTAssertEqual(cameraBattery.label, "Camera battery")
            XCTAssertEqual(cameraBattery.value as? String, "68 percent")
            capture("monitor-\(orientation.rawValue)")
        }
    }

    func testAssistPaletteAndValueDrumRemainReachable() {
        app.launch()
        rotate(.landscapeLeft)
        let expand = app.buttons["monitor.assists.expand"]
        XCTAssertTrue(expand.waitForExistence(timeout: 10))
        let systemFrame = app.buttons["monitor.system.settings"].frame
        for tool in ["PEAK", "FALSE"] {
            let frame = app.buttons["monitor.assist.\(tool)"].frame
            XCTAssertEqual(frame.width, systemFrame.width, accuracy: 1)
            XCTAssertEqual(frame.height, systemFrame.height, accuracy: 1)
        }
        XCTAssertEqual(expand.frame.width, 27, accuracy: 1)
        capture("assist-favorites")
        expand.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        let wave = app.buttons["monitor.assist.WAVE"]
        XCTAssertTrue(wave.waitForExistence(timeout: 5))
        XCTAssertEqual(wave.frame.width, systemFrame.width, accuracy: 1)
        XCTAssertEqual(wave.frame.height, systemFrame.height, accuracy: 1)
        wave.tap()
        capture("assist-palette")
        app.buttons["Collapse View Assist tools"].tap()
        app.buttons["monitor.capture.iso"].tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["Value"].firstMatch.waitForExistence(timeout: 5))
        capture("iso-drum")
    }

    /// SIMULATED existing writable fixture; real touch/lift, binding, and confirmed ISO report.
    func testSIMULATEDVisibleISODrumTapCommitsAndSurvivesPopupReopen() throws {
        #if !targetEnvironment(simulator)
            throw XCTSkip("Writable presentation fixtures are simulator-only")
        #endif
        app.launch()
        rotate(.landscapeLeft)
        let iso = app.buttons["monitor.capture.iso"]
        XCTAssertTrue(iso.waitForExistence(timeout: 10))
        XCTAssertEqual(iso.value as? String, "1600")
        iso.tap()
        let drum = app.descendants(matching: .any)["Value"].firstMatch
        XCTAssertTrue(drum.waitForExistence(timeout: 5))
        XCTAssertTrue(drum.isHittable)
        XCTAssertEqual(drum.value as? String, "1600")

        func assertReported(_ expected: String) {
            let reported = NSPredicate { _, _ in
                drum.value as? String == expected && iso.value as? String == expected
            }
            expectation(for: reported, evaluatedWith: app)
            waitForExpectations(timeout: 5)
            XCTAssertEqual(drum.value as? String, expected)
            XCTAssertEqual(iso.value as? String, expected)
        }
        func tapVisible(_ expected: String) {
            let rows = drum.descendants(matching: .staticText)
                .matching(NSPredicate(format: "label == %@", expected))
            XCTAssertEqual(rows.count, 1, "Tap one actually supplied visible detent")
            let row = rows.firstMatch
            let point = CGPoint(x: row.frame.midX, y: row.frame.midY)
            XCTAssertTrue(drum.frame.contains(point))
            XCTAssertTrue(app.frame.contains(point))
            capture("SIMULATED-iso-drum-before-\(expected)")
            // The drawing row need not own hit testing. Tap its actual visible centre.
            app.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: point.x - app.frame.minX, dy: point.y - app.frame.minY)).tap()
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "SIMULATED-iso-drum-after-\(expected)-tree"
            tree.lifetime = .keepAlways
            add(tree)
            assertReported(expected)
            capture("SIMULATED-iso-drum-reported-\(expected)")
        }

        tapVisible("3200")
        app.buttons["monitor.capture.close"].tap()
        XCTAssertFalse(drum.exists)
        XCTAssertEqual(iso.value as? String, "3200")
        iso.tap()
        XCTAssertTrue(drum.waitForExistence(timeout: 5))
        assertReported("3200")
        capture("SIMULATED-iso-drum-fresh-popup-3200")
        tapVisible("1600")
        app.buttons["monitor.capture.close"].tap()
        XCTAssertEqual(iso.value as? String, "1600")
    }

    func testPortraitToolsStayInPlaceWhenFitFillChanges() {
        app.launchEnvironment["OPV_UI_REVIEW_FIT"] = "1"
        app.launch()
        let aspect = app.buttons.matching(
            NSPredicate(format: "label IN %@", ["Fill frame with feed", "Fit feed in frame"])
        ).firstMatch
        XCTAssertTrue(aspect.waitForExistence(timeout: 10))
        let peak = app.buttons["monitor.assist.PEAK"]
        XCTAssertTrue(peak.waitForExistence(timeout: 5))
        XCTAssertTrue(peak.isHittable, "Portrait collapsed View Assist must show a favorite tool")
        XCTAssertEqual(peak.frame.height, MonitorSystemButtonMetrics.side(tablet: UIDevice.current.userInterfaceIdiom == .pad), accuracy: 1)
        let tools = [
            app.buttons["monitor.assists.expand"],
            peak,
            app.buttons["monitor.system.zoom"],
            app.buttons["monitor.system.gimbalControls"],
            app.descendants(matching: .any)["monitor.system.gimbal"].firstMatch,
            aspect,
        ]
        let frames = tools.map(\.frame)
        for value in ["Fill", "Fit"] {
            aspect.tap()
            expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: aspect)
            waitForExpectations(timeout: 5)
            for (tool, frame) in zip(tools, frames) {
                XCTAssertEqual(tool.frame.minX, frame.minX, accuracy: 0.5)
                XCTAssertEqual(tool.frame.minY, frame.minY, accuracy: 0.5)
                XCTAssertEqual(tool.frame.width, frame.width, accuracy: 0.5)
                XCTAssertEqual(tool.frame.height, frame.height, accuracy: 0.5)
                XCTAssertLessThan(tool.frame.maxY, app.buttons["monitor.capture.iso"].frame.minY)
            }
            capture("portrait-fixed-tools-\(value.lowercased())")
        }
    }

    func testSettingsTabsKeepBaselineSpacingAndSelection() {
        let physicalReview = ProcessInfo.processInfo.environment["OPV_PHYSICAL_UI_REVIEW"] == "1"
        if physicalReview { app.launchEnvironment["OPV_PHYSICAL_UI_REVIEW"] = "1" }
        app.launch()
        let liveSettings = app.buttons["monitor.system.settings"]
        let homeSettings = app.buttons["cameras.settings"]
        expectation(
            for: NSPredicate { _, _ in liveSettings.exists || homeSettings.exists },
            evaluatedWith: app)
        waitForExpectations(timeout: 20)
        // On hardware the launch splash can cover controls already in the AX tree.
        if physicalReview { Thread.sleep(forTimeInterval: 3) }
        let settings = liveSettings.exists ? liveSettings : homeSettings
        XCTAssertTrue(settings.isHittable)
        settings.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            rotate(orientation)
            let link = app.buttons["monitor.settings.tab.Link"]
            let sharing = app.buttons["monitor.settings.tab.Sharing"]
            XCTAssertTrue(link.waitForExistence(timeout: 5))
            XCTAssertGreaterThanOrEqual(link.frame.height, 44 - 0.001)
            XCTAssertGreaterThanOrEqual(sharing.frame.height, 44 - 0.001)
            // main's 6 pt tab spacing; the old shared-edge check failed on main the same way.
            if orientation == .portrait {
                XCTAssertEqual(sharing.frame.minX - link.frame.maxX, 6, accuracy: 0.5)
            } else {
                XCTAssertEqual(sharing.frame.minY - link.frame.maxY, 6, accuracy: 0.5)
            }
            sharing.tap()
            XCTAssertTrue(sharing.isSelected)
            XCTAssertFalse(link.isSelected)
            link.tap()
            XCTAssertTrue(link.isSelected)
            XCTAssertFalse(sharing.isSelected)
            capture("settings-joined-tabs-\(orientation.rawValue)")
        }
    }

    /// A2-24: the problem report opens over the app root and closing it returns to Settings,
    /// in portrait and landscape.
    func testSettingsReportOpensOverTheRootAndReturnsToSettings() {
        launch(ReviewLaunch(screen: .settings))
        let tabs = app.scrollViews["monitor.settings.tabs"]
        XCTAssertTrue(tabs.waitForExistence(timeout: 10))
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            rotate(orientation)
            let system = app.buttons["monitor.settings.tab.System"]
            reveal(system, in: tabs, portrait: orientation == .portrait)
            system.tap()
            let report = app.buttons["support.report.open"]
            XCTAssertTrue(report.waitForExistence(timeout: 5))
            for _ in 0..<4 where !report.isHittable { app.swipeUp() }
            report.tap()
            XCTAssertTrue(app.textViews["What happened?"].waitForExistence(timeout: 5))
            capture("settings-report-\(orientation.rawValue)")
            app.buttons["Close"].firstMatch.tap()
            XCTAssertTrue(system.waitForExistence(timeout: 5))
            XCTAssertFalse(app.textViews["What happened?"].exists)
            XCTAssertTrue(system.isSelected)
        }
    }

    /// A2-84: Settings reopens on the tab it was left on, scrolled where it was left.
    func testSettingsReopenOnTheLastTabAtItsScrollPosition() throws {
        app.launch()
        let open = app.buttons["monitor.system.settings"]
        XCTAssertTrue(open.waitForExistence(timeout: 20))
        open.tap()
        let tabs = app.scrollViews["monitor.settings.tabs"]
        let assist = app.buttons["monitor.settings.tab.View Assist"]
        XCTAssertTrue(tabs.waitForExistence(timeout: 10))
        reveal(assist, in: tabs, portrait: true)
        assist.tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
            .press(forDuration: 0.01,
                thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
        let cards = app.staticTexts.matching(identifier: "monitor.settings.card.title")
        // Measure where the page comes to rest after the fling, the position it must keep.
        var resting = CGRect.null
        for _ in 0..<20 {
            Thread.sleep(forTimeInterval: 0.3)
            let frame = cards.firstMatch.frame
            if frame == resting { break }
            resting = frame
        }
        let window = app.frame
        // The first card title fully inside the page, below the tab rail.
        let marker = try XCTUnwrap(cards.allElementsBoundByIndex.first {
            $0.frame.minY > window.minY + 160 && $0.frame.maxY < window.maxY - 60
        }, "A card title is on screen after scrolling")
        let label = marker.label
        let top = marker.frame.minY
        capture("settings-scroll-before-close")
        app.buttons["Back to live"].tap()
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()
        XCTAssertTrue(assist.waitForExistence(timeout: 5))
        XCTAssertTrue(assist.isSelected, "Settings reopens on the last tab")
        let again = cards.matching(NSPredicate(format: "label == %@", label)).firstMatch
        XCTAssertTrue(again.waitForExistence(timeout: 5))
        // Exact: the page commits the offset it comes to rest at, not the last throttled sample.
        XCTAssertEqual(again.frame.minY, top, accuracy: 0.5, "The tab keeps its scroll position")
        capture("settings-scroll-after-reopen")
    }

    func testSettingsCoverageAndCardTitleSpacing() throws {
        app.launch()
        rotate(.landscapeLeft)
        app.buttons["monitor.system.settings"].tap()
        let back = app.buttons["Back to live"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["monitor.system.record"].isHittable)
        app.buttons["monitor.settings.tab.View Assist"].tap()
        let zebra = app.staticTexts.matching(
            NSPredicate(
                format: "identifier == %@ AND label == %@",
                "monitor.settings.card.title", "Zebra")
        ).firstMatch
        let falseColor = app.staticTexts.matching(
            NSPredicate(format: "identifier == %@ AND label == %@",
                "monitor.settings.card.title", "False Color")).firstMatch
        let evMeter = app.staticTexts.matching(
            NSPredicate(format: "identifier == %@ AND label == %@",
                "monitor.settings.card.title", "EV Meter")).firstMatch
        if app.frame.width > 700 {
            // main: the tool cards stay in one column, with EV Meter and LUT beside them.
            XCTAssertEqual(zebra.frame.minX, falseColor.frame.minX, accuracy: 1,
                "Zebra sits in False Color's column")
            XCTAssertGreaterThan(zebra.frame.minY, falseColor.frame.maxY)
            XCTAssertGreaterThan(evMeter.frame.minX, falseColor.frame.maxX,
                "EV Meter sits beside the tool column")
        }
        for _ in 0..<6 where !zebra.isHittable {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.8))
                .press(
                    forDuration: 0.01,
                    thenDragTo:
                        app.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.4)))
        }
        XCTAssertTrue(zebra.isHittable, "The Zebra title remains visible")
        let title = zebra.frame
        let units = try XCTUnwrap(
            app.staticTexts.matching(identifier: "monitor.settings.row.title")
                .allElementsBoundByIndex
                .filter { $0.label == "Units" && abs($0.frame.minX - title.minX) < 30 }
                .min { abs($0.frame.minY - title.maxY) < abs($1.frame.minY - title.maxY) })
        XCTAssertGreaterThanOrEqual(units.frame.minY - title.maxY, 8)
        capture("settings-zebra-spacing")
        back.tap()
        XCTAssertTrue(app.buttons["monitor.system.record"].isHittable)
        XCTAssertTrue(app.buttons["monitor.capture.iso"].isHittable)
    }

    func testCoveredPickerControlsAreInaccessibleAndReturnWithTheirState() {
        app.launch()
        rotate(.portrait)
        app.buttons["monitor.capture.iso"].tap()
        let panel = app.descendants(matching: .any)["monitor.capture.panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 5))
        for (control, backLabel) in [("settings", "Back to live"), ("media", "Back")] {
            let navigation = app.buttons["monitor.system.\(control)"]
            tapWhenReady(navigation)
            let back = app.buttons[backLabel].firstMatch
            XCTAssertTrue(back.waitForExistence(timeout: 5))
            capture("covered-picker-\(control)")
            // XCTest still inventories mounted layout containers and hidden
            // controls. Test actionable reachability rather than query omission.
            XCTAssertFalse(app.buttons["monitor.capture.close"].isHittable)
            XCTAssertFalse(app.buttons["monitor.system.record"].isHittable)
            XCTAssertFalse(app.buttons["monitor.capture.iso"].isHittable)
            XCTAssertFalse(navigation.isHittable)
            back.tap()
            // The page closes with a transition; read the monitor once it has settled.
            XCTAssertTrue(waitUntilReady(panel), "The same picker returns after \(control)")
            XCTAssertTrue(app.buttons["monitor.capture.close"].isHittable)
            XCTAssertTrue(app.buttons["monitor.system.record"].isHittable)
        }
        app.buttons["monitor.capture.close"].tap()
        XCTAssertTrue(app.buttons["monitor.capture.iso"].isHittable)
    }

    func testRecordHoldDoesNotRecordAndLockedControlsStayBlocked() {
        app.launch()
        let record = app.buttons["monitor.system.record"]
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        record.press(forDuration: 0.6)
        XCTAssertTrue(app.staticTexts["Shooting mode"].waitForExistence(timeout: 5))
        XCTAssertFalse(
            app.buttons["Start"].exists, "Holding Record must not also open its confirmation")
        capture("record-hold-mode")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertFalse(
            app.staticTexts["Shooting mode"].exists,
            "Close must dismiss the recording picker before Lock is tapped"
        )
        app.buttons["monitor.system.lock"].tap()
        let locked = NSPredicate(format: "label == %@", "Unlock monitor controls")
        expectation(for: locked, evaluatedWith: app.buttons["monitor.system.lock"])
        waitForExpectations(timeout: 5)
        capture("monitor-locked")
        XCTAssertFalse(app.buttons["monitor.system.settings"].isEnabled)
        XCTAssertFalse(app.buttons["monitor.system.media"].isEnabled)
        XCTAssertFalse(record.isEnabled)
        record.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertFalse(
            app.buttons["Start"].exists,
            "A touch on the disabled Record control must not open confirmation"
        )
        XCTAssertFalse(app.staticTexts["Shooting mode"].exists)
        app.buttons["monitor.system.lock"].tap()
        XCTAssertTrue(record.isEnabled)
    }

    func testDrawersAndContinuousZoomSurviveRotation() {
        app.launch()
        let gimbal = app.buttons["monitor.system.gimbalControls"]
        XCTAssertTrue(gimbal.waitForExistence(timeout: 10))
        gimbal.tap()
        XCTAssertTrue(app.buttons["Close Gimbal"].waitForExistence(timeout: 5))
        capture("gimbal-portrait")
        rotate(.landscapeLeft)
        XCTAssertTrue(app.buttons["Close Gimbal"].isHittable)
        capture("gimbal-landscape")
        let gimbalPanel = app.otherElements["monitor.inspector"]
        let panelFrame = gimbalPanel.frame
        XCTAssertEqual(panelFrame.width, min(460, app.frame.width * 0.92), accuracy: 1)
        for tab in ["Speed", "Ramp", "Mode"] {
            app.buttons[tab].firstMatch.tap()
            XCTAssertTrue(app.descendants(matching: .any)["Value"].firstMatch.exists)
            XCTAssertEqual(gimbalPanel.frame.width, panelFrame.width, accuracy: 1)
            XCTAssertEqual(gimbalPanel.frame.height, panelFrame.height, accuracy: 1)
            capture("gimbal-tab-\(tab)")
        }
        app.buttons["Close Gimbal"].tap()
        app.buttons["monitor.system.zoom"].press(forDuration: 0.55)
        let dial = app.descendants(matching: .any)["monitor.zoom.dial"].firstMatch
        XCTAssertTrue(dial.waitForExistence(timeout: 5))
        for control in ["record", "display", "settings", "media"] {
            XCTAssertFalse(
                app.buttons["monitor.system.\(control)"].isHittable,
                "The zoom modal must cover underlying \(control) controls")
        }
        capture("zoom-dial-landscape")
        XCTAssertGreaterThan(
            dial.frame.height, dial.frame.width,
            "Landscape zoom disc must be a trailing half-circle")
        XCTAssertGreaterThan(
            dial.frame.minX, app.frame.midX - 24,
            "Landscape zoom disc must sit on the trailing edge, not over the picture")
        XCTAssertEqual(dial.frame.maxX, app.frame.maxX, accuracy: 12)
        rotate(.portrait)
        XCTAssertTrue(dial.isHittable)
        XCTAssertGreaterThan(
            dial.frame.width, dial.frame.height,
            "Portrait zoom disc must be a bottom half-circle")
        XCTAssertEqual(
            dial.frame.maxY, app.frame.maxY, accuracy: 12,
            "Portrait zoom disc must sit on the screen bottom edge")
        let record = app.buttons["monitor.system.record"]
        XCTAssertTrue(record.exists)
        XCTAssertFalse(
            record.isHittable,
            "The portrait zoom disc covers the bottom system controls")
        capture("zoom-dial-portrait")
        app.buttons["Close zoom dial"].tap()
        let iso = app.buttons["monitor.capture.iso"]
        let display = app.buttons["monitor.system.display"]
        // Dismissal keeps the overlay mounted through its exit animation.
        expectation(
            for: NSPredicate { _, _ in
                !dial.exists && iso.isHittable && record.isHittable && display.isHittable
            }, evaluatedWith: app)
        waitForExpectations(timeout: 3)
        XCTAssertTrue(app.buttons["monitor.capture.iso"].isHittable)
        XCTAssertTrue(app.buttons["monitor.system.record"].isHittable)
        XCTAssertTrue(app.buttons["monitor.system.display"].isHittable)
    }

    func testFocusRecenterShowsInPortraitAndLandscape() {
        app.launch()
        let reset = app.buttons["monitor.system.focusReset"]
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            rotate(orientation)
            XCTAssertTrue(app.buttons["monitor.system.record"].waitForExistence(timeout: 10))
            // An off-centre tap-to-focus is what offers Recenter.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.3)).tap()
            XCTAssertTrue(reset.waitForExistence(timeout: 5))
            XCTAssertTrue(reset.isHittable)
            capture("focus-recenter-\(orientation.rawValue)")
            reset.tap()
            XCTAssertTrue(reset.waitForNonExistence(timeout: 5))
        }
    }

    func testAssistInspectorTabsSurviveRotation() {
        app.launch()
        app.buttons["monitor.assists.expand"].tap()
        let peak = app.buttons["monitor.assist.PEAK"]
        XCTAssertTrue(peak.waitForExistence(timeout: 5))
        peak.press(forDuration: 0.55)
        let inspector = app.otherElements["monitor.inspector"]
        XCTAssertTrue(inspector.waitForExistence(timeout: 5))
        capture("assist-inspector-portrait")
        rotate(.landscapeRight)
        XCTAssertTrue(inspector.exists)
        // The palette chips keep the same labels in the tree under the inspector: use its tab.
        inspector.buttons["Zebra"].tap()
        XCTAssertTrue(app.buttons["Close Zebra"].waitForExistence(timeout: 5))
        capture("assist-inspector-landscape")
    }

    func testAssistInspectorRepeatedTabSwitchesKeepOneStablePanel() {
        app.launch()
        rotate(.landscapeLeft)
        app.buttons["monitor.assists.expand"].tap()
        let peak = app.buttons["monitor.assist.PEAK"]
        XCTAssertTrue(peak.waitForExistence(timeout: 5))
        peak.press(forDuration: 0.55)
        let inspector = app.otherElements["monitor.inspector"]
        XCTAssertTrue(inspector.waitForExistence(timeout: 5))
        let initialFrame = inspector.frame
        for iteration in 0..<20 {
            for title in ["False Color", "Zebra", "Peaking"] {
                // The palette chips under the inspector share these labels: tap the inspector's tab.
                inspector.buttons[title].tap()
                XCTAssertEqual(
                    app.state, .runningForeground, "Terminated at \(iteration): \(title)")
                XCTAssertTrue(app.buttons["Close \(title)"].waitForExistence(timeout: 3))
                XCTAssertEqual(inspector.frame.width, initialFrame.width, accuracy: 1)
                XCTAssertEqual(inspector.frame.height, initialFrame.height, accuracy: 1)
                if iteration == 0 { capture("assist-options-\(title)") }
            }
        }
        capture("assist-inspector-stress")
        app.buttons["Close Peaking"].tap()
        XCTAssertTrue(app.buttons["monitor.system.record"].isHittable)
    }

    func testTopRecordingFormatOpensFromLandscape() {
        app.launch()
        rotate(.landscapeLeft)
        let format = app.buttons["monitor.capture.format"]
        XCTAssertTrue(format.isHittable)
        XCTAssertGreaterThanOrEqual(format.frame.minY, 0)
        format.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["monitor.capture.panel"].firstMatch.waitForExistence(
                timeout: 5))
        capture("capture-top-format-landscape")
    }

    func testCameraPickersUseReferenceTopAndBottomAnchors() {
        app.launch()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            rotate(orientation)
            let identifiers =
                ["iso", "shutter", "exposure", "wb", "focus", "audio", "format"]
                + (orientation == .landscapeLeft ? ["color", "mode"] : [])
            for id in identifiers {
                app.buttons["monitor.capture.\(id)"].tap()
                let panel = app.descendants(matching: .any)["monitor.capture.panel"].firstMatch
                XCTAssertTrue(panel.waitForExistence(timeout: 5), id)
                XCTAssertEqual(panel.frame.midX, app.frame.midX, accuracy: 1, id)
                XCTAssertLessThanOrEqual(panel.frame.maxY, app.frame.maxY + 1, id)
                if ["format", "color", "mode"].contains(id), orientation == .landscapeLeft {
                    // The top-edge categories keep the one popup top margin (no top inset on a
                    // phone in landscape; OpenCine Fixtures/popup-top-margin.tsv).
                    XCTAssertEqual(
                        panel.frame.minY, app.frame.minY + MonitorCapturePopupLayout.topMargin(safeTop: 0),
                        accuracy: 1, id)
                } else {
                    XCTAssertGreaterThan(panel.frame.minY, app.frame.minY, id)
                }
                XCTAssertTrue(app.buttons["monitor.system.record"].isHittable, id)
                XCTAssertTrue(app.buttons["monitor.system.display"].isHittable, id)
                XCTAssertFalse(app.buttons["monitor.system.zoom"].isHittable, id)
                if orientation == .landscapeLeft {
                    XCTAssertFalse(app.buttons["monitor.system.settings"].isHittable, id)
                    XCTAssertFalse(app.buttons["monitor.system.media"].isHittable, id)
                }
                capture("capture-\(id)-\(orientation.rawValue)")
                app.buttons["Close"].firstMatch.tap()
                XCTAssertFalse(panel.exists)
            }
        }
    }

    func testTopPickerKeepsLowerReadoutsInteractiveAndCanBeReplaced() {
        app.launch()
        for orientation in [UIDeviceOrientation.landscapeLeft, .landscapeRight] {
            rotate(orientation)
            for id in ["format", "color", "mode"] {
                app.buttons["monitor.capture.\(id)"].tap()
                let panel = app.descendants(matching: .any)["monitor.capture.panel"].firstMatch
                XCTAssertTrue(panel.waitForExistence(timeout: 5), id)
                // The top-edge categories keep the one popup top margin (no top inset on a
                // phone in landscape; OpenCine Fixtures/popup-top-margin.tsv).
                XCTAssertEqual(
                    panel.frame.minY, app.frame.minY + MonitorCapturePopupLayout.topMargin(safeTop: 0),
                    accuracy: 1, id)
                XCTAssertLessThan(panel.frame.maxY, app.frame.maxY - 1, id)
                let iso = app.buttons["monitor.capture.iso"]
                XCTAssertTrue(iso.isHittable, id)
                iso.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                // Both edges keep the top margin, so the replacement shows as the bottom
                // drawer's anchored bottom edge, not as a lower top edge.
                let replacement = NSPredicate { _, _ in
                    panel.exists && abs(panel.frame.maxY - self.app.frame.maxY) <= 1
                }
                expectation(for: replacement, evaluatedWith: app)
                waitForExpectations(timeout: 3)
                // Full ISO details can extend above the midpoint on short
                // landscape screens; the reference anchors its bottom edge.
                XCTAssertGreaterThan(panel.frame.minY, app.frame.minY, id)
                XCTAssertEqual(panel.frame.maxY, app.frame.maxY, accuracy: 1, id)
                XCTAssertEqual(app.buttons.matching(identifier: "monitor.capture.close").count, 1)
                app.buttons["monitor.capture.close"].tap()
                XCTAssertFalse(panel.exists)
            }
        }
    }

    func testTopReadoutPaddingOpensThePickerWithoutMovingItsLabel() {
        app.launch()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .landscapeRight] {
            rotate(orientation)
            let controls = orientation == .portrait ? ["format"] : ["format", "color", "mode"]
            for id in controls {
                let readout = app.buttons["monitor.capture.\(id)"]
                XCTAssertTrue(readout.isHittable, id)
                let center = readout.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                center.withOffset(CGVector(dx: 0, dy: 18)).tap()
                let panel = app.descendants(matching: .any)["monitor.capture.panel"].firstMatch
                XCTAssertTrue(panel.waitForExistence(timeout: 5), "Padding tap: \(id)")
                app.buttons["monitor.capture.close"].tap()
                XCTAssertFalse(panel.exists)
            }
        }
    }

    func testAudioMeterMovesAndRetainsOrientationOptions() {
        app.launch()
        rotate(.landscapeLeft)
        app.buttons["monitor.assists.expand"].tap()
        let audio = app.buttons["monitor.assist.AUDIO"]
        XCTAssertTrue(audio.waitForExistence(timeout: 5))
        audio.tap()
        app.buttons["Collapse View Assist tools"].tap()
        let meter = app.descendants(matching: .any)["monitor.audio.meter"].firstMatch
        XCTAssertTrue(meter.waitForExistence(timeout: 5))
        let original = meter.frame
        XCTAssertEqual(original.width, 28, accuracy: 1)
        XCTAssertEqual(original.height, 168, accuracy: 1)
        XCTAssertLessThan(original.midX, app.frame.midX)
        XCTAssertEqual(original.midY, app.frame.midY, accuracy: 1)
        let start = meter.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 130, dy: -40)))
        XCTAssertGreaterThan(meter.frame.midX, original.midX + 90)
        meter.press(forDuration: 0.55)
        let horizontal = app.buttons["Horizontal"].firstMatch
        XCTAssertTrue(horizontal.waitForExistence(timeout: 5))
        horizontal.tap()
        app.switches["Show dB values"].tap()
        capture("audio-options-horizontal-db")
        app.buttons["Close Audio Levels"].tap()
        XCTAssertEqual(meter.frame.width, 168, accuracy: 1)
        XCTAssertEqual(meter.frame.height, 28, accuracy: 1)
        capture("audio-meter-moved-horizontal")
    }

    func testFalseColorReferenceStartsCenteredAndCanBePlaced() {
        app.launch()
        rotate(.landscapeLeft)
        app.buttons["monitor.assists.expand"].tap()
        app.buttons["monitor.assist.FALSE"].tap()
        app.buttons["Collapse View Assist tools"].tap()
        let key = app.descendants(matching: .any)["monitor.falseColor.reference"].firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: 5))
        XCTAssertEqual(key.frame.midX, app.frame.midX, accuracy: 1)
        XCTAssertEqual(key.frame.midY, app.frame.midY, accuracy: 1)
        let original = key.frame
        capture("false-color-reference-centered")
        let start = key.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 50, dy: -60)))
        XCTAssertGreaterThan(key.frame.midX, original.midX + 30)
        XCTAssertLessThan(key.frame.midY, original.midY - 40)
        capture("false-color-reference-placed")
    }

    func testMediaPageAdaptsToOrientation() {
        launch(ReviewLaunch(screen: .media))
        let navigation = app.otherElements["monitor.page.navigation"]
        XCTAssertTrue(navigation.waitForExistence(timeout: 10))
        rotate(.portrait)
        XCTAssertGreaterThan(navigation.frame.width, navigation.frame.height)
        rotate(.landscapeLeft)
        capture("media-rotation-regression")
        XCTAssertLessThan(
            navigation.frame.width, navigation.frame.height,
            "Landscape media must use its full-height navigation column")
        XCTAssertLessThan(
            navigation.frame.maxX, app.frame.midX,
            "Landscape navigation must leave room for the media detail")
    }

    func testBackButtonsStayOutsideFullHeightSidebarsAndMediaLayoutTogglesInPlace() {
        app.launch()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            rotate(orientation)
            for (control, backLabel) in [("settings", "Back to live"), ("media", "Back")] {
                let systemButtonFrame = app.buttons["monitor.system.settings"].frame
                app.buttons["monitor.system.\(control)"].tap()
                let back = app.buttons[backLabel].firstMatch
                XCTAssertTrue(back.waitForExistence(timeout: 5))
                let heading = app.otherElements["monitor.page.heading"]
                let navigation = app.otherElements["monitor.page.navigation"]
                XCTAssertTrue(navigation.frame.contains(heading.frame))
                XCTAssertEqual(back.frame.width, systemButtonFrame.width, accuracy: 1)
                XCTAssertEqual(back.frame.height, systemButtonFrame.height, accuracy: 1)
                if orientation == .portrait {
                    XCTAssertTrue(navigation.frame.contains(back.frame))
                    XCTAssertLessThan(back.frame.maxX, heading.frame.minX)
                } else {
                    XCTAssertLessThan(back.frame.maxX, navigation.frame.minX)
                    XCTAssertEqual(back.frame.minY, systemButtonFrame.minY, accuracy: 1)
                    XCTAssertGreaterThan(navigation.frame.height, app.frame.height * 0.8)
                }
                XCTAssertTrue(back.isHittable)
                if control == "media" {
                    let displayControls = app.otherElements["monitor.media.displayControls"]
                    if orientation == .portrait {
                        XCTAssertGreaterThan(displayControls.frame.minY, app.frame.height * 0.8)
                        XCTAssertGreaterThan(displayControls.frame.minY, navigation.frame.maxY)
                    } else {
                        XCTAssertTrue(navigation.frame.contains(displayControls.frame))
                        XCTAssertEqual(
                            displayControls.frame.maxY, navigation.frame.maxY - 10, accuracy: 1)
                    }
                    XCTAssertFalse(app.buttons["Refresh camera media"].exists)
                    let filter = app.buttons["monitor.media.filter"]
                    let sort = app.buttons["Sort"]
                    XCTAssertTrue(filter.isHittable)
                    XCTAssertTrue(sort.isHittable)
                    XCTAssertEqual(filter.frame.height, sort.frame.height, accuracy: 1)
                    XCTAssertEqual(filter.frame.midY, sort.frame.midY, accuracy: 1)
                    filter.tap()
                    let popup = app.otherElements["monitor.media.filter.popup"]
                    XCTAssertTrue(popup.waitForExistence(timeout: 2))
                    XCTAssertGreaterThanOrEqual(popup.frame.minX, -0.5)
                    XCTAssertGreaterThanOrEqual(popup.frame.minY, -0.5)
                    XCTAssertLessThanOrEqual(popup.frame.maxX, app.frame.width + 0.5)
                    XCTAssertLessThanOrEqual(popup.frame.maxY, app.frame.height + 0.5)
                    app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).tap()
                    XCTAssertTrue(popup.waitForNonExistence(timeout: 2))
                    let grid = app.buttons["monitor.media.layout.grid"]
                    let list = app.buttons["monitor.media.layout.list"]
                    XCTAssertTrue(grid.isHittable)
                    XCTAssertTrue(list.isHittable)
                    XCTAssertEqual(grid.frame.midY, list.frame.midY, accuracy: 1)
                    XCTAssertEqual(grid.frame.width, 32, accuracy: 1)
                    XCTAssertEqual(grid.frame.height, 28, accuracy: 1)
                    XCTAssertEqual(displayControls.frame.width, 172, accuracy: 2)
                    XCTAssertEqual(displayControls.frame.height, 34, accuracy: 2)
                    for size in ["Small", "Medium", "Large"] {
                        let button = app.buttons["\(size) thumbnails"]
                        XCTAssertTrue(button.isHittable)
                        XCTAssertTrue(displayControls.frame.contains(button.frame))
                        XCTAssertEqual(button.frame.midY, grid.frame.midY, accuracy: 1)
                        XCTAssertEqual(button.frame.width, 28, accuracy: 1)
                        XCTAssertEqual(button.frame.height, 28, accuracy: 1)
                    }
                    let originalGrid = grid.frame
                    XCTAssertTrue(
                        (grid.value as? String)?.contains("Selected") == true
                            || grid.isSelected)
                    list.tap()
                    XCTAssertTrue(
                        list.isSelected || (list.value as? String)?.contains("Selected") == true)
                    XCTAssertEqual(grid.frame.minX, originalGrid.minX, accuracy: 1)
                    XCTAssertEqual(grid.frame.width, originalGrid.width, accuracy: 1)
                    grid.tap()
                    XCTAssertTrue(
                        grid.isSelected || (grid.value as? String)?.contains("Selected") == true)
                }
                capture("\(control)-page-header-\(orientation.rawValue)")
                back.tap()
                XCTAssertTrue(app.buttons["monitor.system.record"].isHittable)
            }
        }
    }

    func testPopulatedMediaLayoutsAndPlayback() {
        let reviews = [
            ("media-grid", ReviewLaunch(screen: .media, mediaCount: 12)),
            ("media-list", ReviewLaunch(screen: .media, layout: .list, mediaCount: 12)),
            ("media-selection", ReviewLaunch(screen: .media, mediaCount: 12)),
            ("playback", ReviewLaunch(screen: .playback, mediaCount: 12)),
        ]
        for (name, review) in reviews {
            launch(review)
            let expected =
                review.screen == .playback
                ? app.buttons["Back to media"] : app.staticTexts["Media"].firstMatch
            XCTAssertTrue(expected.waitForExistence(timeout: 10))
            if name == "media-selection" {
                XCTAssertTrue(app.staticTexts[Self.clip(1)].waitForExistence(timeout: 10))
                mediaClipCenter(Self.clip(1)).press(
                    forDuration: 0.4, thenDragTo: mediaClipCenter(Self.clip(3)), withVelocity: .slow,
                    thenHoldForDuration: 0)
                XCTAssertTrue(app.staticTexts["3 selected"].waitForExistence(timeout: 5))
            }
            capture(name + "-portrait")
            rotate(.landscapeLeft)
            capture(name + "-landscape")
            app.terminate()
            XCUIDevice.shared.orientation = .portrait
        }
    }

    func testMediaDragSelectionEntersFromHoldAndDeselectsFromSelectedClip() {
        for layout in [MonitorMediaLayout.grid, .list] {
            launch(ReviewLaunch(screen: .media, layout: layout, mediaCount: 12))
            XCTAssertTrue(app.staticTexts[Self.clip(1)].waitForExistence(timeout: 10))
            XCTAssertFalse(app.buttons["Select \(Self.clip(1))"].exists)
            let first = mediaClipCenter(Self.clip(1))
            let fourth = mediaClipCenter(Self.clip(4))
            first.press(
                forDuration: 0.4, thenDragTo: fourth, withVelocity: .slow, thenHoldForDuration: 0)
            XCTAssertTrue(app.staticTexts["4 selected"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["Deselect \(Self.clip(1))"].exists)
            capture("media-drag-selected")
            first.press(
                forDuration: 0.4, thenDragTo: fourth, withVelocity: .slow, thenHoldForDuration: 0)
            XCTAssertTrue(app.staticTexts["0 selected"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["Exit selection"].exists)
            XCTAssertFalse(app.buttons["Back to media"].exists)
            app.buttons["Exit selection"].tap()
            XCTAssertFalse(app.buttons["Select \(Self.clip(1))"].exists)
            app.terminate()
        }
    }

    func testMediaDragSelectionAutoScrollsAtBothEdgesAndStopsOnRelease() {
        launch(ReviewLaunch(screen: .media, mediaCount: 12))
        XCTAssertTrue(app.staticTexts[Self.clip(1)].waitForExistence(timeout: 10))
        app.buttons["Large thumbnails"].tap()
        let gallery = app.scrollViews["monitor.media.gallery"]
        let first = app.staticTexts[Self.clip(1)].coordinate(
            withNormalizedOffset: CGVector(dx: 0.5, dy: -2))
        let bottom = gallery.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1)).withOffset(
            CGVector(dx: 0, dy: -10))
        first.press(
            forDuration: 0.4, thenDragTo: bottom, withVelocity: .fast, thenHoldForDuration: 6)
        XCTAssertTrue(app.buttons["Deselect \(Self.clip(12))"].isHittable)
        XCTAssertTrue(app.staticTexts["12 selected"].exists)
        let last = app.buttons["Deselect \(Self.clip(12))"]
        let stoppedFrame = last.frame
        Thread.sleep(forTimeInterval: 0.3)
        XCTAssertEqual(last.frame.minY, stoppedFrame.minY, accuracy: 1)
        let top = gallery.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(
            CGVector(dx: 0, dy: 5))
        mediaClipCenter(Self.clip(12)).press(
            forDuration: 0.4, thenDragTo: top, withVelocity: .fast, thenHoldForDuration: 6)
        XCTAssertTrue(app.staticTexts["0 selected"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Select \(Self.clip(1))"].isHittable)
        capture("media-drag-returned-to-top")
    }

    func testMediaDragSelectionPreservesNativeScrollingAndSidewaysRange() {
        for layout in [MonitorMediaLayout.grid, .list] {
            launch(ReviewLaunch(screen: .media, layout: layout, mediaCount: 12))
            XCTAssertTrue(app.staticTexts[Self.clip(1)].waitForExistence(timeout: 10))
            let gallery = app.scrollViews["monitor.media.gallery"]
            XCTAssertTrue(gallery.waitForExistence(timeout: 5))
            mediaClipCenter(Self.clip(1)).press(
                forDuration: 0.4, thenDragTo: mediaClipCenter(Self.clip(2)),
                withVelocity: .slow,
                thenHoldForDuration: 0)
            XCTAssertTrue(app.staticTexts["2 selected"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["Exit selection"].exists)

            if layout == .list {
                mediaClipCenter(Self.clip(3)).press(
                    forDuration: 0.05,
                    thenDragTo: mediaClipCenter(Self.clip(3)).withOffset(
                        CGVector(dx: 80, dy: 4)),
                    withVelocity: .slow, thenHoldForDuration: 0)
                XCTAssertTrue(app.staticTexts["3 selected"].waitForExistence(timeout: 5))
            } else {
                mediaClipCenter(Self.clip(3)).press(
                    forDuration: 0.05, thenDragTo: mediaClipCenter(Self.clip(4)),
                    withVelocity: .slow, thenHoldForDuration: 0)
                XCTAssertTrue(app.staticTexts["4 selected"].waitForExistence(timeout: 5))
            }
            let selected = layout == .list ? "3 selected" : "4 selected"
            let before = visibleReviewClips()
            gallery.swipeUp(velocity: .fast)
            var after = visibleReviewClips()
            if after == before {
                gallery.swipeUp(velocity: .fast)
                after = visibleReviewClips()
            }
            XCTAssertTrue(app.staticTexts[selected].exists)
            XCTAssertTrue(app.buttons["Exit selection"].exists)
            XCTAssertFalse(app.buttons["Back to media"].exists)
            XCTAssertNotEqual(
                before, after, "\(layout) must scroll natively while selection stays active")
            gallery.swipeDown(velocity: .fast)
            XCTAssertTrue(app.staticTexts[Self.clip(1)].waitForExistence(timeout: 5))
            XCTAssertTrue(app.staticTexts[selected].exists)

            let origin = mediaClipCenter(Self.clip(1))
            origin.press(
                forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: 4, dy: 220)),
                withVelocity: .fast, thenHoldForDuration: 0)
            XCTAssertTrue(app.staticTexts[selected].exists)
            XCTAssertFalse(app.buttons["Back to media"].exists)

            origin.press(
                forDuration: 0.4, thenDragTo: mediaClipCenter(Self.clip(4)),
                withVelocity: .slow,
                thenHoldForDuration: 0)
            XCTAssertTrue(app.staticTexts["0 selected"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["Exit selection"].exists)
            app.buttons["Exit selection"].tap()
            XCTAssertFalse(app.buttons["Select \(Self.clip(1))"].exists)
            app.terminate()
        }
    }

    func testHomePairAndOperatorPages() {
        let expected: [(ReviewLaunch.Screen, String)] = [
            (.cameras, "Your cameras"), (.pair, "Find your camera"), (.settings, "Operator Setup"),
            (.media, "Media"),
        ]
        for (screen, title) in expected {
            launch(ReviewLaunch(screen: screen))
            XCTAssertTrue(app.staticTexts[title].firstMatch.waitForExistence(timeout: 10))
            if screen == .pair {
                XCTAssertTrue(
                    app.staticTexts[
                        "Before pairing, turn off DJI Frame Tap and force quit DJI Mimo."
                    ].firstMatch.exists)
            }
            capture(screen.rawValue + "-portrait")
            rotate(.landscapeLeft)
            capture(screen.rawValue + "-landscape")
            app.terminate()
            XCUIDevice.shared.orientation = .portrait
        }
    }

    func testAllOperatorTabsRetainSelectionAcrossRotation() {
        launch(ReviewLaunch(screen: .settings))
        let tabs = app.scrollViews["monitor.settings.tabs"]
        XCTAssertTrue(tabs.waitForExistence(timeout: 10))
        let sections = [
            ("Link", "Connection state and link behavior."),
            ("Sharing", "Share this feed with OpenPocketCine devices on the same camera Wi-Fi."),
            ("View Assist", "Behavior for live-view tools."),
            ("Controls", "Touch behavior and safety."),
            ("Display", "Live view buttons and chrome."),
            ("Storage", "Local cache and integrations."),
            ("System", "App-level behavior."),
        ]
        for (title, subtitle) in sections {
            let tab = app.buttons["monitor.settings.tab.\(title)"]
            reveal(tab, in: tabs, portrait: true)
            XCTAssertTrue(tab.isHittable, "\(title) must be reachable in the scrolling tab rail")
            tab.tap()
            XCTAssertTrue(app.staticTexts[subtitle].waitForExistence(timeout: 5))
            capture(
                "settings-\(title.lowercased().replacingOccurrences(of: " ", with: "-"))-portrait")
        }
        rotate(.landscapeLeft)
        XCTAssertTrue(app.staticTexts["App-level behavior."].exists)
        for (title, subtitle) in sections {
            let tab = app.buttons["monitor.settings.tab.\(title)"]
            reveal(tab, in: tabs, portrait: false)
            XCTAssertTrue(tab.isHittable)
            tab.tap()
            XCTAssertTrue(app.staticTexts[subtitle].waitForExistence(timeout: 5))
            capture(
                "settings-\(title.lowercased().replacingOccurrences(of: " ", with: "-"))-landscape")
        }
    }

    func testPlaybackInfoLoopAndShareReturnToTheSamePlayer() {
        launch(ReviewLaunch(screen: .playback))
        let info = app.buttons["Clip information"]
        XCTAssertTrue(info.waitForExistence(timeout: 10))
        info.tap()
        let closeInfo = app.buttons["Close clip information"]
        XCTAssertTrue(closeInfo.waitForExistence(timeout: 5))
        capture("playback-info-portrait")
        rotate(.landscapeLeft)
        XCTAssertTrue(closeInfo.isHittable)
        capture("playback-info-landscape")
        closeInfo.tap()
        let loop = app.buttons["Loop playback"]
        XCTAssertEqual(loop.value as? String, "Off")
        loop.tap()
        XCTAssertEqual(loop.value as? String, "On")
        app.buttons["Share clip"].tap()
        XCTAssertTrue(app.staticTexts["Frame.io"].firstMatch.waitForExistence(timeout: 5))
        capture("playback-share-landscape")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertEqual(loop.value as? String, "On", "Dismissing Share must preserve player state")
        app.buttons["Hide playback controls"].tap()
        let restore = app.buttons["Show playback controls"]
        XCTAssertTrue(restore.waitForExistence(timeout: 5))
        restore.tap()
        XCTAssertTrue(info.isHittable)
        XCTAssertEqual(loop.value as? String, "On")
    }

    func testPlaybackChromeAndCameraHomeSafeAreas() {
        launch(ReviewLaunch(screen: .cameras))
        for orientation in [UIDeviceOrientation.landscapeLeft, .landscapeRight] {
            rotate(orientation)
            let pair = app.buttons["cameras.pair"]
            XCTAssertTrue(pair.waitForExistence(timeout: 10))
            XCTAssertEqual(pair.frame.midX, app.frame.midX, accuracy: 2)
            capture("centered-cameras-\(orientation.rawValue)")
        }
        app.terminate()
        // Delete is offered only for a connected camera's clip.
        launch(ReviewLaunch(screen: .playback, source: .camera, connected: true))
        for orientation in [UIDeviceOrientation.landscapeLeft, .landscapeRight, .portrait] {
            rotate(orientation)
            let back = app.buttons["Back to media"]
            XCTAssertTrue(back.waitForExistence(timeout: 10))
            XCTAssertTrue(back.isHittable)
            // One system button size on phone and tablet (48 pt since #447).
            XCTAssertEqual(back.frame.width, MonitorSystemButtonMetrics.side(tablet: UIDevice.current.userInterfaceIdiom == .pad), accuracy: 1)
            for title in [
                "Favorite clip", "Clip information", "Share clip", "Delete clip from camera",
            ] {
                let button = app.buttons[title]
                XCTAssertTrue(button.isHittable, title)
                XCTAssertLessThanOrEqual(button.frame.maxX, app.frame.maxX - 12, title)
                XCTAssertGreaterThanOrEqual(button.frame.minX, 12, title)
            }
            capture("polished-playback-\(orientation.rawValue)")
        }
        rotate(.landscapeLeft)
        app.buttons["monitor.assists.expand"].tap()
        app.buttons["monitor.assist.LUT"].press(forDuration: 0.6)
        let inspector = app.otherElements["monitor.inspector"]
        XCTAssertTrue(inspector.waitForExistence(timeout: 5))
        let lut = inspector.buttons["LUT"].firstMatch
        XCTAssertTrue(lut.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(lut.frame.minX, 55)
        capture("playback-assist-cutout-clearance")
        app.buttons["Close LUT"].tap()
        app.buttons["Share clip"].tap()
        let scroll = app.scrollViews["monitor.share.optionsScroll"]
        let upcoming = app.staticTexts["monitor.share.upcoming"]
        for _ in 0..<5 where !upcoming.isHittable && scroll.exists { scroll.swipeUp() }
        for name in [
            "Google Drive", "Dropbox", "NAS (SMB)", "LucidLink", "Backblaze B2", "Vimeo Review",
        ] {
            XCTAssertTrue(upcoming.label.contains(name), name)
        }
        capture("share-upcoming-destinations")
    }

    /// #406: saved cameras show their setups; Add setup offers Wi-Fi or Hotspot. Chips and
    /// Connect are not tapped here because they start a real connection.
    func testSavedCameraSetupChipsAndAddSetupFlow() {
        launch(ReviewLaunch(screen: .cameras))
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            rotate(orientation)
            let wifi = app.buttons["cameras.setup.wifi"]
            XCTAssertTrue(wifi.waitForExistence(timeout: 10))
            XCTAssertTrue(app.buttons["cameras.setup.phoneHotspot"].exists)
            XCTAssertEqual(app.buttons.matching(identifier: "cameras.setup.cameraWiFi").count, 2)
            XCTAssertGreaterThanOrEqual(wifi.frame.height, 43.5)
            // Only the Nano fixture has a setup left to add.
            let add = app.buttons["cameras.addSetup"]
            XCTAssertEqual(app.buttons.matching(identifier: "cameras.addSetup").count, 1)
            capture("camera-setup-chips-\(orientation.rawValue)")
            // Landscape shows one and a half cards; the Nano's chip is below the fold.
            for _ in 0..<3 where !add.isHittable { app.scrollViews.firstMatch.swipeUp() }
            add.tap()
            let chooseWiFi = app.buttons["addSetup.wifi"]
            XCTAssertTrue(chooseWiFi.waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["addSetup.phoneHotspot"].isHittable)
            capture("add-setup-choose-\(orientation.rawValue)")
            chooseWiFi.tap()
            // Wi-Fi asks for location (iOS names the current network only with it).
            let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard")
                .buttons["Allow While Using App"]
            if allow.waitForExistence(timeout: 3) { allow.tap() }
            // Wi-Fi scans on open; the simulator has no camera, so it says so.
            XCTAssertTrue(
                app.descendants(matching: .any)["addSetup.scanStatus"].waitForExistence(timeout: 5))
            capture("add-setup-wifi-\(orientation.rawValue)")
            app.navigationBars.buttons["Add setup"].tap()
            app.buttons["addSetup.phoneHotspot"].tap()
            let name = app.textFields["addSetup.hotspotName"]
            XCTAssertTrue(name.waitForExistence(timeout: 5))
            XCTAssertTrue(
                app.otherElements["addSetup.hotspotStatus"].exists
                    || app.staticTexts.containing(
                        NSPredicate(format: "label CONTAINS 'Personal Hotspot'")
                    ).count > 0)
            capture("add-setup-hotspot-\(orientation.rawValue)")
            app.navigationBars.buttons["Add setup"].tap()
            app.navigationBars.buttons["Cancel"].tap()
            XCTAssertTrue(add.waitForExistence(timeout: 5))
            app.scrollViews.firstMatch.swipeDown()
        }
    }

    func testMultiviewReusesStationNetworkWizard() {
        launch(ReviewLaunch(screen: .cameras))
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            rotate(orientation)
            let multiview = app.buttons["cameras.multiview"]
            XCTAssertTrue(multiview.waitForExistence(timeout: 10))
            multiview.tap()
            let wifi = app.buttons["multiview.setup.wifi"]
            XCTAssertTrue(wifi.waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["multiview.setup.phoneHotspot"].isHittable)
            capture("multiview-setup-choose-\(orientation.rawValue)")
            wifi.tap()
            let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard")
                .buttons["Allow While Using App"]
            if allow.waitForExistence(timeout: 2) { allow.tap() }
            XCTAssertTrue(
                app.descendants(matching: .any)["multiview.setup.scanStatus"]
                    .waitForExistence(timeout: 5))
            let other = app.buttons["Other network…"]
            XCTAssertTrue(other.isHittable, "Manual entry remains available during the scan")
            XCTAssertLessThanOrEqual(other.frame.maxY, app.frame.maxY)
            XCTAssertLessThan(app.frame.maxY - other.frame.maxY, 90)
            other.tap()
            let alert = app.alerts["Other network"]
            alert.textFields.firstMatch.typeText("Test network")
            alert.buttons["Next"].tap()
            let password = app.secureTextFields["multiview.setup.password"]
            XCTAssertTrue(password.waitForExistence(timeout: 5))
            let connect = app.buttons["multiview.setup.connect"]
            XCTAssertTrue(connect.isHittable)
            XCTAssertLessThan(app.frame.maxY - connect.frame.maxY, 90)
            if orientation != .portrait {
                let summary = app.descendants(matching: .any)["multiview.setup.networkSummary"]
                    .firstMatch
                let field = app.descendants(matching: .any)["multiview.setup.password.field"]
                    .firstMatch
                XCTAssertEqual(summary.frame.minY, field.frame.minY, accuracy: 1)
            }
            capture("multiview-password-layout-\(orientation.rawValue)")
            password.tap()
            capture("multiview-password-focused-\(orientation.rawValue)")
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
            XCTAssertLessThanOrEqual(connect.frame.maxY, app.keyboards.firstMatch.frame.minY + 1)
            password.typeText("short")
            XCTAssertFalse(app.buttons["multiview.setup.connect"].isEnabled)
            app.buttons["Show password"].tap()
            XCTAssertTrue(app.textFields["multiview.setup.password"].exists)
            capture("multiview-setup-password-\(orientation.rawValue)")
            app.navigationBars.buttons.element(boundBy: 0).tap()
            app.navigationBars.buttons.element(boundBy: 0).tap()
            app.buttons["multiview.setup.phoneHotspot"].tap()
            XCTAssertTrue(
                app.textFields["multiview.setup.hotspotName"].waitForExistence(timeout: 5))
            capture("multiview-setup-hotspot-\(orientation.rawValue)")
            app.navigationBars.buttons.element(boundBy: 0).tap()
            app.navigationBars.buttons["Cancel"].tap()
            XCTAssertTrue(multiview.waitForExistence(timeout: 10))
        }
    }

    /// The simulator never has a hotspot, so a hotspot connect must ask first. Cancel
    /// leaves the camera untouched.
    func testHotspotConnectAsksToTurnOnPersonalHotspot() {
        launch(ReviewLaunch(screen: .cameras))
        rotate(.portrait)
        let hotspot = app.buttons["cameras.setup.phoneHotspot"]
        XCTAssertTrue(hotspot.waitForExistence(timeout: 10))
        hotspot.tap()
        let alert = app.alerts["Turn on Personal Hotspot"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.buttons["Open Settings"].exists)
        XCTAssertTrue(alert.buttons["Connect"].exists)
        // Main named the camera that joins the hotspot.
        XCTAssertTrue(
            alert.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Studio camera joins this iPhone’s hotspot'"))
                .firstMatch.exists)
        capture("hotspot-connect-prompt")
        alert.buttons["Cancel"].tap()
        XCTAssertFalse(app.staticTexts["CONNECTING"].exists)
    }

    func testConnectingCardShowsOneProgressLine() {
        launch(ReviewLaunch(screen: .cameras, state: "connecting"))
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            rotate(orientation)
            let progress = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label BEGINSWITH 'Moving the camera to Studio-5G'"))
                .firstMatch
            XCTAssertTrue(progress.waitForExistence(timeout: 10))
            XCTAssertTrue(app.buttons["Cancel connecting to Studio camera"].exists)
            capture("connecting-progress-\(orientation.rawValue)")
        }
    }

    /// A nearby camera reads as main showed it, and Pair connects it at once on the four pages.
    func testNearbyPairStartsThePocketWizard() {
        launch(ReviewLaunch(screen: .cameras))
        rotate(.portrait)
        let pair = app.buttons["Pair OsmoPocket3-4D5E"]
        XCTAssertTrue(pair.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Pocket · Osmo Pocket 3 · nearby"].exists)
        XCTAssertTrue(app.staticTexts["Needs approval on the camera"].exists)
        capture("nearby-card")
        pair.tap()
        XCTAssertTrue(
            app.staticTexts[
                "If the camera shows Approve, tap it on that camera's screen. First-time pairing can wait up to 90 seconds."
            ].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Look for an Approve / pairing prompt"].exists)
        XCTAssertTrue(app.staticTexts["Connecting (Bluetooth)…"].exists, "the live line is the connect's phase")
        // Main's rail: step 2 is the approve page, not the connect plan's Bluetooth step.
        XCTAssertTrue(app.descendants(matching: .any)["Step 2: Approve on the camera, current"].exists)
        capture("pair-approve-from-nearby")
    }

    /// The wizard's Wi-Fi page and a Bluetooth permission failure, as main showed them.
    func testPairWizardWiFiPageAndBluetoothFailure() {
        let pages: [(String, [String])] = [
            (
                "pair-join",
                [
                    "We read the camera's network over Bluetooth, then join its Wi-Fi for you.",
                    "Tap Join when iOS asks to join the camera network", "Bluetooth link", "Camera Wi-Fi",
                ]
            ),
            (
                "pair-bluetooth",
                [
                    "OpenPocketCine needs Bluetooth access to find the camera. Open Settings, turn on Bluetooth for OpenPocketCine, then try again.",
                    "Open Settings",
                ]
            ),
        ]
        for (state, texts) in pages {
            launch(ReviewLaunch(screen: .pair, state: state))
            rotate(.portrait)
            XCTAssertTrue(app.staticTexts[texts[0]].waitForExistence(timeout: 10), state)
            for text in texts.dropFirst() {
                XCTAssertTrue(app.staticTexts[text].firstMatch.exists || app.buttons[text].exists, "\(state): \(text)")
            }
            capture(state)
            app.terminate()
        }
    }

    /// A setup chip's menu is main's: Forget for a setup that moves the camera, no Rename setup.
    func testSetupChipMenuOffersForgetButNoRename() {
        launch(ReviewLaunch(screen: .cameras))
        rotate(.portrait)
        let hotspot = app.buttons["cameras.setup.phoneHotspot"]
        XCTAssertTrue(hotspot.waitForExistence(timeout: 10))
        hotspot.press(forDuration: 1.2)
        let forget = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Forget '")).firstMatch
        XCTAssertTrue(forget.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Rename setup"].exists)
        capture("setup-chip-menu")
    }

    func testTeleprompterImportsAndTogglesOverTheExistingLiveMonitor() throws {
        // This fixture runs on the task simulator; reading another test process’s clipboard can prompt.
        defer { UIPasteboard.general.items = [] }
        UIPasteboard.general.string = String(
            repeating:
                "Welcome to our camera test.\n\nRead over the picture and keep camera controls reachable.\n\n",
            count: 6)
        let clip = ProcessInfo.processInfo.environment["OPV_SIM_FEED_CLIP"]
        var environment = clip.map { ["OPV_SIM_FEED_CLIP": $0] } ?? [:]
        if clip != nil { environment["OPV_PHYSICAL_UI_REVIEW"] = "1" }
        launch(ReviewLaunch(screen: .live),
            environment: environment)
        rotate(.landscapeLeft)
        let record = app.buttons["monitor.system.record"]
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        struct FrameReceipt: Decodable {
            let sourceIdentity: String?
            let sourcePresentations: Int?
            let sourceFrameAt: Double?
            let cameraRecording: Bool?
        }
        enum FrameFailure: Error { case unavailable }
        func frames() throws -> FrameReceipt {
            let values = app.descendants(matching: .any).matching(
                identifier: "opencine.native.qualification").allElementsBoundByIndex
                .compactMap { $0.value as? String }
            guard let value = values.first else { throw FrameFailure.unavailable }
            let receipt = try JSONDecoder().decode(FrameReceipt.self, from: Data(value.utf8))
            print("SIMULATED-PROMPT observed frames=\(receipt.sourcePresentations ?? -1) at=\(receipt.sourceFrameAt ?? -1)")
            return receipt
        }
        func expectNewFrames(after before: FrameReceipt) throws {
            let advanced = NSPredicate { _, _ in
                guard let next = try? frames(), let count = next.sourcePresentations,
                    let previous = before.sourcePresentations, let frameAt = next.sourceFrameAt,
                    let previousFrameAt = before.sourceFrameAt else { return false }
                return next.sourceIdentity == before.sourceIdentity && count > previous
                    && frameAt > previousFrameAt + 0.15
            }
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: advanced,
                object: nil)], timeout: 12), .completed, "The existing native picture keeps advancing")
            let next = try frames()
            XCTAssertEqual(next.sourceIdentity, before.sourceIdentity)
            XCTAssertEqual(next.cameraRecording, before.cameraRecording)
            print("SIMULATED-PROMPT native frames \(before.sourcePresentations ?? -1) -> \(next.sourcePresentations ?? -1), owner unchanged")
        }
        let initialFrames = try clip.map { _ in try frames() }
        if let initialFrames { try expectNewFrames(after: initialFrames) }
        app.buttons["monitor.system.settings"].tap()
        let tabs = app.scrollViews["monitor.settings.tabs"]
        XCTAssertTrue(tabs.waitForExistence(timeout: 10))
        let controls = app.buttons["monitor.settings.tab.Controls"]
        reveal(controls, in: tabs, portrait: false)
        controls.tap()
        let open = app.buttons["settings.controls.teleprompter"]
        for _ in 0..<8 where !open.isHittable { app.swipeUp() }
        XCTAssertTrue(open.isHittable)
        open.tap()
        XCTAssertTrue(app.buttons["teleprompter.import.paste"].waitForExistence(timeout: 5))
        app.buttons["teleprompter.import.paste"].tap()
        XCTAssertTrue(
            app.descendants(matching: .any).matching(identifier: "teleprompter.import.preview")
                .firstMatch.waitForExistence(timeout: 5))
        capture("teleprompter-import-preview-landscape")
        app.buttons["teleprompter.import.use"].tap()
        let overlay = app.descendants(matching: .any)["teleprompter.overlay"].firstMatch
        XCTAssertTrue(overlay.waitForExistence(timeout: 10))
        if let resumedFrames = try clip.map({ _ in try frames() }) {
            try expectNewFrames(after: resumedFrames)
        }
        XCTAssertTrue(record.isHittable)
        let prompt = app.buttons["monitor.assist.PROMPT"]
        capture("teleprompter-live-overlay-landscape")
        let recordingLabel = record.label
        for orientation in [UIDeviceOrientation.portrait, .landscapeRight, .landscapeLeft] {
            rotate(orientation, settling: overlay)
            let frame = overlay.frame
            XCTAssertTrue(app.frame.insetBy(dx: -1, dy: -1).contains(frame))
            if orientation == .portrait {
                XCTAssertGreaterThan(frame.height, app.frame.width * 9 / 16 * 1.5)
            } else {
                XCTAssertGreaterThan(frame.height, app.frame.height * 0.4)
            }
            XCTAssertGreaterThan(frame.width, app.frame.width * (orientation == .portrait ? 0.75 : 0.6))
            for id in ["monitor.system.record", "monitor.system.settings", "monitor.system.media",
                "monitor.system.lock", "monitor.capture.iso", "monitor.capture.shutter"] {
                let control = app.buttons[id]
                if control.exists {
                    XCTAssertTrue(control.isHittable, "Reader leaves \(id) reachable")
                    XCTAssertFalse(frame.intersects(control.frame), "Reader clears \(id)")
                }
            }
            XCTAssertTrue(app.buttons["teleprompter.play"].isHittable)
            XCTAssertTrue(app.buttons["teleprompter.reset"].isHittable)
            XCTAssertTrue(app.buttons["teleprompter.settings"].isHittable)
            XCTAssertEqual(record.label, recordingLabel)
            capture("teleprompter-expanded-\(orientation.rawValue)")
            if orientation == .portrait {
                app.buttons["monitor.capture.iso"].tap()
                let close = app.buttons["monitor.capture.close"]
                XCTAssertTrue(close.waitForExistence(timeout: 5))
                close.tap()
                XCTAssertTrue(overlay.waitForExistence(timeout: 5))
            }
        }

        let lock = app.buttons["monitor.system.lock"]
        let play = app.buttons["teleprompter.play"]
        let reset = app.buttons["teleprompter.reset"]
        let quickSettings = app.buttons["teleprompter.settings"]
        XCTAssertTrue(lock.isHittable && play.exists && reset.exists && quickSettings.isHittable)
        XCTAssertGreaterThan(play.frame.midX, app.frame.midX)
        XCTAssertLessThan(play.frame.minX, reset.frame.minX)
        XCTAssertLessThan(reset.frame.minX, quickSettings.frame.minX)
        lock.tap()
        XCTAssertFalse(play.isEnabled)
        XCTAssertFalse(reset.isEnabled)
        XCTAssertFalse(quickSettings.isEnabled)
        lock.tap()
        XCTAssertTrue(play.isEnabled && reset.isEnabled && quickSettings.isEnabled)
        // The speed steps sit in the same bar and never stop a running script.
        let faster = app.buttons["teleprompter.faster"]
        XCTAssertTrue(faster.isHittable && app.buttons["teleprompter.slower"].isHittable)
        XCTAssertLessThan(faster.frame.maxX, play.frame.minX + 1)
        let shownSpeed = app.descendants(matching: .any)["teleprompter.speed.value"].firstMatch
        let startSpeed = try XCTUnwrap(Int(shownSpeed.value as? String ?? ""))
        play.tap()
        XCTAssertEqual(play.label, "Pause")
        faster.tap()
        XCTAssertEqual(shownSpeed.value as? String, String(startSpeed / 5 * 5 + 5))
        XCTAssertEqual(play.label, "Pause")
        reset.tap()
        XCTAssertEqual(play.label, "Play")
        revealPromptInLandscape(prompt)
        prompt.tap()
        XCTAssertFalse(overlay.exists)
        XCTAssertTrue(record.isHittable)
        revealPromptInLandscape(prompt)
        prompt.tap()
        XCTAssertTrue(overlay.waitForExistence(timeout: 5))
        let collapse = app.buttons["monitor.assists.collapse"]
        if collapse.isHittable { collapse.tap() }
        let scriptText = app.descendants(matching: .any)["teleprompter.script"].firstMatch
        XCTAssertTrue(scriptText.waitForExistence(timeout: 5))
        XCTAssertTrue(scriptText.isHittable)
        let beforeOpacity = try clip.map { _ in try frames() }
        quickSettings.tap()
        XCTAssertTrue(app.buttons["monitor.assist.close"].waitForExistence(timeout: 5))
        let opacity = app.sliders["teleprompter.opacity"]
        XCTAssertTrue(opacity.waitForExistence(timeout: 5))
        let options = app.scrollViews.containing(
            .button, identifier: "teleprompter.manage").firstMatch
        for _ in 0..<6 where !options.frame.contains(opacity.frame) { options.swipeUp() }
        XCTAssertTrue(opacity.isHittable && options.frame.contains(opacity.frame))
        let wasOpaque = opacity.value as? String == "100%"
        opacity.adjust(toNormalizedSliderPosition: wasOpaque ? 0 : 1)
        XCTAssertEqual(opacity.value as? String, wasOpaque ? "0%" : "100%")
        capture("teleprompter-quick-controls-landscape")
        app.buttons["monitor.assist.close"].tap()
        XCTAssertTrue(app.buttons["monitor.assist.close"].waitForNonExistence(timeout: 5))
        if let beforeOpacity { try expectNewFrames(after: beforeOpacity) }
        let liveReaderFrame = overlay.frame
        quickSettings.tap()
        let manage = app.buttons["teleprompter.manage"]
        let managerScroll = app.scrollViews.containing(.button, identifier: "teleprompter.manage").firstMatch
        for _ in 0..<6 where !manage.isHittable { managerScroll.swipeDown() }
        manage.tap()
        let managerControls = app.descendants(matching: .any)["teleprompter.manager.controls"].firstMatch
        XCTAssertTrue(managerControls.waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["teleprompter.manager.preview"].firstMatch.exists)
        rotate(.portrait)
        XCTAssertTrue(app.buttons["teleprompter.read"].isHittable)
        revealManagerControl(app.sliders["teleprompter.fontSize"])
        revealManagerControl(app.sliders["teleprompter.speed"])
        capture("teleprompter-settings-portrait")
        rotate(.landscapeLeft)
        revealManagerControl(app.sliders["teleprompter.fontSize"])
        app.sliders["teleprompter.fontSize"].adjust(toNormalizedSliderPosition: 1)
        let speed = app.sliders["teleprompter.speed"]
        revealManagerControl(speed)
        let thumb = speed.coordinate(withNormalizedOffset: .init(dx: speed.normalizedSliderPosition, dy: 0.5))
        thumb.press(forDuration: 0.1, thenDragTo: speed.coordinate(withNormalizedOffset: .init(dx: 1.05, dy: 0.5)))
        XCTAssertEqual(speed.value as? String, "300")
        capture("teleprompter-settings-landscape")
        app.buttons["teleprompter.read"].tap()
        let reader = app.descendants(matching: .any)["teleprompter.reader"].firstMatch
        XCTAssertTrue(reader.waitForExistence(timeout: 5))
        XCTAssertEqual(reader.frame.width, app.frame.width, accuracy: 1)
        XCTAssertEqual(reader.frame.height, app.frame.height, accuracy: 1)
        XCTAssertGreaterThan(reader.frame.width, liveReaderFrame.width)
        XCTAssertGreaterThan(reader.frame.height, liveReaderFrame.height)
        capture("teleprompter-calibrated-reader-landscape")
        quickSettings.tap()
        revealManagerControl(app.sliders["teleprompter.fontSize"])
        revealManagerControl(app.buttons["teleprompter.edit"], nearTop: true)
        app.buttons["teleprompter.edit"].tap()
        let editor = app.textViews["teleprompter.script.editor"]
        editor.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        let done = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Done")).firstMatch
        XCTAssertTrue(done.isHittable && editor.isHittable)
        XCTAssertGreaterThanOrEqual(editor.frame.height, 44)
        XCTAssertLessThanOrEqual(editor.frame.maxY, app.keyboards.firstMatch.frame.minY + 1)
        capture("teleprompter-editor-keyboard-landscape")
        done.tap()
        app.buttons["teleprompter.close"].tap()
        if let restoredFrames = try clip.map({ _ in try frames() }) { try expectNewFrames(after: restoredFrames) }
    }

    /// A2-32 product ruling 2026-10-16: the remote shutter row sits in Controls with Z's wording and
    /// its choice survives a relaunch.
    func testRemoteShutterSettingAppearsAndPersistsAfterRelaunch() throws {
        app.launchEnvironment.merge(ReviewLaunch(screen: .settings).environment) { $1 }
        app.launch()
        func remoteShutter() -> XCUIElement {
            let tabs = app.scrollViews["monitor.settings.tabs"]
            XCTAssertTrue(tabs.waitForExistence(timeout: 10))
            let tab = app.buttons["monitor.settings.tab.Controls"]
            reveal(tab, in: tabs, portrait: true)
            tab.tap()
            let row = app.buttons["Bluetooth Remote Shutter"]
            for _ in 0..<12 where !row.isHittable { app.swipeUp() }
            XCTAssertTrue(row.isHittable, "The remote shutter row is in Controls: \(app.debugDescription)")
            return row
        }
        let row = remoteShutter()
        let original = try XCTUnwrap(row.value as? String)
        XCTAssertTrue(["On", "Off"].contains(original))
        row.tap()
        let changed = original == "On" ? "Off" : "On"
        XCTAssertEqual(row.value as? String, changed)
        capture("SIMULATED-remote-shutter-setting")
        app.terminate()
        app.launch()
        let restored = remoteShutter()
        XCTAssertEqual(restored.value as? String, changed, "The remote shutter choice persists")
        restored.tap()
        XCTAssertEqual(restored.value as? String, original)
    }

    private func revealManagerControl(_ control: XCUIElement, nearTop: Bool = false) {
        let scroll = app.scrollViews.containing(.slider, identifier: "teleprompter.speed").firstMatch
        for _ in 0..<6 where !control.isHittable {
            if nearTop { scroll.swipeDown() } else { scroll.swipeUp() }
        }
        XCTAssertTrue(control.isHittable)
    }

    private func revealPromptInLandscape(_ prompt: XCUIElement) {
        guard !prompt.isHittable else { return }
        let expand = app.buttons["monitor.assists.expand"]
        if expand.isHittable { expand.tap() }
        let palette = app.scrollViews.containing(.button, identifier: prompt.identifier).firstMatch
        for _ in 0..<8 where !prompt.isHittable { palette.swipeLeft() }
        XCTAssertTrue(prompt.isHittable)
    }

    private func reveal(_ tab: XCUIElement, in rail: XCUIElement, portrait: Bool) {
        for _ in 0..<6 where !tab.isHittable {
            if portrait {
                if tab.frame.minX < rail.frame.minX { rail.swipeRight() } else { rail.swipeLeft() }
            } else {
                if tab.frame.minY < rail.frame.minY { rail.swipeDown() } else { rail.swipeUp() }
            }
        }
    }

    /// The clip at a gallery position (1 is the newest) of a twelve-clip review, named as the
    /// app's review stages them: one a minute from 2026-09-12 12:00 UTC.
    private static func clip(_ position: Int) -> String {
        let number = 13 - position
        return String(format: "DJI_2026091212%02d00_%04d_D.MP4", number - 1, number)
    }

    private func mediaClipCenter(_ filename: String) -> XCUICoordinate {
        // Asset identities are opaque: the clip is the gallery cell named by its filename.
        app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH 'monitor.media.clip.' AND label == %@", filename)
        ).firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    }

    private func visibleReviewClips() -> [String] {
        (1...12).map(Self.clip).filter { name in
            let clip = app.staticTexts[name]
            return clip.exists && clip.isHittable
        }
    }
}
