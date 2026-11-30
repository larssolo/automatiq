import XCTest

/// Walks through every screen in the simulator. Fails on a crash or a missing control, and saves a
/// screenshot of each step to $SHOT_DIR when it's set (pass it as TEST_RUNNER_SHOT_DIR).
final class TextFoxUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-resetData", "YES", "-paywall", "NO", "-skipIntro", "YES"]
        app.launch()
        allowNotifications()
    }

    /// The first launch asks for notifications (the demo has scheduled macros); say yes.
    private func allowNotifications() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
    }

    private func shot(_ name: String) {
        let png = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] {
            try? png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }

    func testListShowsDemoMacrosAndFolders() {
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Family"].exists)
        XCTAssertTrue(app.staticTexts["5 of 6 live"].exists)
        shot("01-list")

        // Closing a folder hides its macros.
        app.staticTexts["Family"].tap()
        XCTAssertFalse(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 1))
        shot("02-folder-closed")
        app.staticTexts["Family"].tap()
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 2))

        // Search.
        app.buttons["Search macros"].tap()
        app.typeText("late")
        XCTAssertTrue(app.staticTexts["Running late"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.staticTexts["Kids' bedtime"].exists)
        shot("03-search")
        app.buttons["Close search"].tap()
    }

    func testEditorSectionsAndTriggers() {
        app.staticTexts["Good morning, Mom"].tap()
        XCTAssertTrue(app.staticTexts["MACRO"].waitForExistence(timeout: 3))
        shot("10-editor-top")

        app.buttons["moreOptions"].tap()
        XCTAssertTrue(app.staticTexts["Random days"].waitForExistence(timeout: 2))
        shot("11-editor-more")

        app.swipeUp(); app.swipeUp()
        XCTAssertTrue(app.staticTexts["MESSAGE"].waitForExistence(timeout: 2))
        shot("12-editor-message")
        app.swipeUp(); app.swipeUp()
        XCTAssertTrue(app.staticTexts["AI VARIATION"].waitForExistence(timeout: 2))
        shot("13-editor-ai")

        // Back to the top, but no further: one swipe too many closes the unchanged editor.
        for _ in 0..<8 where !app.buttons["Manual"].isHittable { app.swipeDown(); sleep(1) }
        for trigger in ["Manual", "Auto-reply", "Location"] {
            app.buttons[trigger].tap()
            if trigger == "Location" { sleep(5) } // let the map tiles load
            shot("14-trigger-\(trigger)")
        }
        // Back to where it was: no changes, so Cancel just closes.
        app.buttons["Scheduled"].tap()
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 2))

        // Leaving with changes asks first.
        app.staticTexts["Good morning, Mom"].tap()
        let name = app.textFields["nameField"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap(); name.typeText("!")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Discard"].waitForExistence(timeout: 2))
        app.buttons["Discard"].tap()
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 2))
    }

    func testCreateMacroThenDeleteAndUndo() {
        app.buttons["New"].tap()
        app.buttons["New macro"].tap()
        XCTAssertTrue(app.staticTexts["New macro"].waitForExistence(timeout: 3))

        // Saving an empty form lists what's missing.
        app.buttons["Save"].tap()
        for _ in 0..<5 { app.swipeUp() }
        XCTAssertTrue(app.staticTexts["Give the macro a name"].waitForExistence(timeout: 2))
        shot("20-new-problems")
        // Scroll back up only until the name field shows (one swipe too many would close the sheet).
        let name = app.textFields["nameField"]
        for _ in 0..<6 where !name.isHittable { app.swipeDown(velocity: .slow) }

        name.tap(); name.typeText("Hello Dad")
        app.buttons["Manual"].tap()
        let number = app.textFields["number0"]
        number.tap(); number.typeText("+4511223344")
        let message = app.textFields["messageField"]
        message.tap(); message.typeText("Hi Dad, it's {ugedag}!")
        shot("21-new-filled")
        app.buttons["Save"].tap()

        let card = app.staticTexts["Hello Dad"]
        XCTAssertTrue(card.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["6 of 7 live"].exists)
        shot("22-new-saved")

        card.press(forDuration: 1.0)
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 2))
        shot("23-deleted")
        app.buttons["Undo"].tap()
        XCTAssertTrue(card.waitForExistence(timeout: 2))
    }

    func testSendTestFromTheEditor() {
        // "Send now (test)" answers on top of the editor (it used to wait until the editor closed).
        let card = app.staticTexts["Running late"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        XCTAssertTrue(app.navigationBars["Edit macro"].waitForExistence(timeout: 3))
        let test = app.buttons["Send now (test)"]
        for _ in 0..<4 where !test.isHittable { app.swipeUp() }
        test.tap()
        let toast = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'logged the message instead'")).firstMatch
        XCTAssertTrue(toast.waitForExistence(timeout: 4))
        XCTAssertTrue(app.navigationBars["Edit macro"].exists)
        shot("22-editor-test-send")
    }

    func testSendNowLogsInTheSimulator() {
        let card = app.staticTexts["Running late"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.press(forDuration: 1.5)
        if !app.buttons["Send now"].waitForExistence(timeout: 2) { card.press(forDuration: 1.5) }
        app.buttons["Send now"].tap()
        // The simulator has no Messages, so the attempt is logged as failed.
        app.buttons["Log"].tap()
        XCTAssertTrue(app.staticTexts["FAILED · Running late"].waitForExistence(timeout: 3))
        shot("30-log")
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Quiet hours"].waitForExistence(timeout: 2))
        shot("31-settings")
        // Send automatically: the set-up steps (iOS 27: one shortcut; older: plus one automation per time).
        let setup = app.buttons.matching(NSPredicate(format: "label == 'Set up TextFox Send' OR label == 'How'")).firstMatch
        XCTAssertTrue(setup.waitForExistence(timeout: 3))
        setup.tap()
        XCTAssertTrue(app.staticTexts["TextFox Send"].waitForExistence(timeout: 3))
        shot("32-shortcut-steps")
        sleep(1)
        app.buttons["Done"].tap()
        sleep(2)
        // It sits low on the screen, behind the tab bar; scroll it up in small steps (a full swipe
        // can carry it past the top).
        let more = app.buttons["Auto-replies and other triggers"]
        for _ in 0..<6 where !(more.isHittable && more.frame.minY > 120 && more.frame.maxY < app.frame.height - 140) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)))
            sleep(1)
        }
        more.tap()
        XCTAssertTrue(app.staticTexts["Auto-reply"].waitForExistence(timeout: 3))
        shot("33-shortcuts-guide")
        app.buttons["Done"].tap()
    }

    func testScheduledNotificationIsDelivered() {
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 5))
        // Debug link: a send notification for this macro in 3 seconds.
        app.terminate()
        app.launchArguments = ["-paywall", "NO", "-skipIntro", "YES", "-open", "textfox://test-fire/Running late"]
        app.launch()
        XCUIDevice.shared.press(.home)
        sleep(6)
        // Open Notification Center (swipe down from the top) and find it.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.005))
            .press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.7)))
        let note = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Running about 10 minutes late")).firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 8))
        shot("40-notification")
        XCUIDevice.shared.press(.home)
    }

    func testNotificationSendAndSkipAreLogged() {
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 5))
        app.terminate()
        // (Names without apostrophes: the test runner escapes them in launch arguments.)
        app.launchArguments = ["-paywall", "NO", "-skipIntro", "YES", "-open", "textfox://test-tap/Running late"]
        app.launch()
        // The link is handled on appear (and switches to the list); wait for that before opening the log.
        XCTAssertTrue(app.staticTexts["Running late"].waitForExistence(timeout: 5))
        sleep(1)
        // The simulator can't send texts, so Send logs the planned send as failed.
        app.buttons["Log"].tap()
        XCTAssertTrue(app.staticTexts["FAILED · Running late"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["This device can't send text messages"].exists)
        app.terminate()
        app.launchArguments = ["-paywall", "NO", "-skipIntro", "YES", "-open", "textfox://test-skip/Good morning, Mom"]
        app.launch()
        sleep(2)
        app.buttons["Log"].tap()
        XCTAssertTrue(app.staticTexts["Skipped"].waitForExistence(timeout: 5))
        shot("41-notification-logged")
    }

    func testWaitingTextCanBeEditedBeforeSending() {
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 5))
        app.terminate()
        app.launchArguments = ["-paywall", "NO", "-skipIntro", "YES", "-open", "textfox://test-waiting/Running late"]
        app.launch()
        XCTAssertTrue(app.staticTexts["1 text ready to send"].waitForExistence(timeout: 5))
        app.descendants(matching: .any)["readyEdit"].firstMatch.tap()
        let field = app.textFields["waitingText"].exists ? app.textFields["waitingText"] : app.textViews["waitingText"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        shot("45-waiting-edit")
        // No Gemini key in the simulator: asking for a suggestion says how to turn AI on.
        app.buttons["waitingSuggest"].tap()
        XCTAssertTrue(app.staticTexts["Add your Gemini key in Settings → AI to get suggestions"].waitForExistence(timeout: 5))
        field.tap()
        field.typeText(" Edited here.")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Edited here.")).firstMatch.waitForExistence(timeout: 5))
        shot("46-waiting-saved")
        // Send uses exactly that text; the simulator can't send, so it's logged as failed with it.
        app.buttons["readySend"].firstMatch.tap()
        app.buttons["Log"].tap()
        XCTAssertTrue(app.staticTexts["FAILED · Running late"].waitForExistence(timeout: 5))
    }

    func testPaywallAsksToStartTheTrial() {
        app.terminate()
        app.launchArguments = ["-resetData", "YES", "-paywall", "YES", "-skipIntro", "YES"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Start your free 30-day trial to run your macros."].waitForExistence(timeout: 5))
        shot("50-trial-banner")
        // A run before the trial opens the unlock sheet instead of sending.
        let card = app.staticTexts["Running late"]
        card.press(forDuration: 1.5)
        if !app.buttons["Send now"].waitForExistence(timeout: 2) { card.press(forDuration: 1.5) }
        app.buttons["Send now"].tap()
        XCTAssertTrue(app.staticTexts["Try TextFox free for 30 days"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Start 30-day free trial"].exists)
        shot("51-unlock-sheet")
    }

    func testIntroAndFirstLaunchGuide() {
        app.terminate()
        app.launchArguments = ["-resetData", "YES", "-paywall", "NO"]
        app.launch()
        allowNotifications()
        XCTAssertTrue(app.staticTexts["Meet TextFox"].waitForExistence(timeout: 8))
        shot("60-onboarding")
        for _ in 0..<3 { app.buttons["Next"].tap() }
        XCTAssertTrue(app.staticTexts["Free for 30 days"].waitForExistence(timeout: 3))
        app.buttons["Let's go"].tap()
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 5))
        // Seen once: the next launch goes straight to the list after the fox.
        app.terminate()
        app.launchArguments = ["-paywall", "NO"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["Meet TextFox"].exists)
    }

    /// App Store screenshots; runs only from scripts/screenshots.sh (which sets STORE_SHOTS).
    func testAppStoreScreenshots() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["STORE_SHOTS"] != nil, "Only for scripts/screenshots.sh")
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 5))
        sleep(1)
        shot("1-macros")
        app.staticTexts["Good morning, Mom"].tap()
        XCTAssertTrue(app.staticTexts["MACRO"].waitForExistence(timeout: 3))
        sleep(1)
        shot("2-editor")
        app.swipeUp(); app.swipeUp(); app.swipeUp()
        sleep(1)
        shot("3-message-ai")
        app.buttons["Cancel"].tap()
        app.terminate()
        app.launchArguments = ["-paywall", "NO", "-skipIntro", "YES", "-open", "textfox://widget-preview"]
        app.launch()
        sleep(2)
        shot("4-widgets")
        app.terminate()
        app.launchArguments = ["-paywall", "NO", "-skipIntro", "YES", "-open", "textfox://settings"]
        app.launch()
        XCTAssertTrue(app.buttons["Auto-replies and other triggers"].waitForExistence(timeout: 5))
        app.buttons["Auto-replies and other triggers"].tap()
        sleep(1)
        shot("5-shortcuts")
    }
}
