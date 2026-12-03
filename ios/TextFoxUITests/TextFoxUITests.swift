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

    /// iOS 27 shows Send automatically as three steps (get, switch on, test).
    private var supportsThreeSteps: Bool { ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27 }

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
        // (Get opens the shared iCloud link, which leaves the app, so it's only checked here.)
        let setup = app.buttons.matching(NSPredicate(format: "identifier == 'getSend' OR label == 'Get'")).firstMatch
        XCTAssertTrue(setup.waitForExistence(timeout: 3))
        if supportsThreeSteps { XCTAssertTrue(app.staticTexts["Switch it on"].exists) }
        shot("32-shortcut-steps")
        // It sits low on the screen, behind the tab bar; scroll it up in small steps (a full swipe
        // can carry it past the top).
        let more = app.buttons["Auto-replies, charging, Wi-Fi and Bluetooth"]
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

    func testTappingTheNotificationOpensTheTextToEdit() {
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 5))
        app.terminate()
        app.launchArguments = ["-paywall", "NO", "-skipIntro", "YES", "-open", "textfox://test-open/Running late"]
        app.launch()
        // Like Android: the tap shows the text first, to edit, ask for a new suggestion, skip or send.
        let field = app.textFields["waitingText"].exists ? app.textFields["waitingText"] : app.textViews["waitingText"]
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["waitingSend"].exists)
        shot("44-notification-opens-edit")
        field.tap()
        field.typeText(" From the notification.")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["1 text ready to send"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "From the notification.")).firstMatch.exists)
    }

    /// Screens for the how-to films in docs/ios/films (runs only with TEST_RUNNER_FILM_SHOTS=1).
    func testFilmShots() throws {
        guard ProcessInfo.processInfo.environment["FILM_SHOTS"] != nil else { throw XCTSkip("Set TEST_RUNNER_FILM_SHOTS=1") }
        XCTAssertTrue(app.staticTexts["Good morning, Mom"].waitForExistence(timeout: 5))
        func scrollTo(_ e: XCUIElement) {
            for _ in 0..<10 where !(e.exists && e.isHittable && e.frame.minY > 140 && e.frame.maxY < app.frame.height - 160) {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
                sleep(1)
            }
        }
        app.buttons["Settings"].tap()
        let get = app.buttons["getSend"]
        scrollTo(get)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.42)))
        sleep(1)
        shot("s-settings-send")
        let more = app.buttons["Auto-replies, charging, Wi-Fi and Bluetooth"]
        scrollTo(more)
        shot("s-settings-more")
        more.tap()
        XCTAssertTrue(app.staticTexts["Auto-reply"].waitForExistence(timeout: 3))
        sleep(1)
        shot("s-guide-1")
        app.swipeUp(); sleep(1)
        shot("s-guide-2")
        app.buttons["Done"].tap()
        sleep(1)
        app.terminate()
        app.launchArguments = ["-paywall", "NO", "-skipIntro", "YES", "-open", "textfox://new"]
        app.launch()
        let charging = app.descendants(matching: .any)["Charging"].firstMatch
        XCTAssertTrue(charging.waitForExistence(timeout: 5))
        charging.tap()
        sleep(1)
        scrollTo(app.descendants(matching: .any)["stateTarget"].exists ? app.buttons["Get the shortcut"] : app.buttons["Get the shortcut"])
        shot("s-editor-charging")
        app.terminate()
        app.launchArguments = ["-paywall", "NO", "-skipIntro", "YES", "-open", "textfox://test-open/Running late"]
        app.launch()
        XCTAssertTrue(app.buttons["waitingSend"].waitForExistence(timeout: 8))
        sleep(1)
        shot("s-edit-card")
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
        // A fresh simulator asks for notifications when the editor opens; answer it so it isn't in the shot.
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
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
        XCTAssertTrue(app.buttons["Auto-replies, charging, Wi-Fi and Bluetooth"].waitForExistence(timeout: 5))
        app.buttons["Auto-replies, charging, Wi-Fi and Bluetooth"].tap()
        sleep(1)
        shot("5-shortcuts")
    }

    /// The purchase screens App Review asks for, one per in-app purchase (trial, unlock, early bird).
    /// Needs a simulator whose Keychain has no trial yet; scripts/screenshots.sh resets it.
    func testPurchaseReviewShots() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["STORE_SHOTS"] != nil, "Only for scripts/screenshots.sh")
        app.terminate()
        app.launchArguments = ["-resetData", "YES", "-skipIntro", "YES", "-open", "textfox://unlock"]
        app.launch()
        let start = app.buttons["Start 30-day free trial"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        sleep(1)
        shot("iap-1-trial")
        start.tap()
        let code = app.buttons["Have a code?"]
        XCTAssertTrue(code.waitForExistence(timeout: 5))
        sleep(1)
        shot("iap-2-unlock")
        code.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("TEXTFOX50")
        app.buttons["Apply"].tap()
        XCTAssertTrue(app.staticTexts["Early-bird code applied."].waitForExistence(timeout: 3))
        if app.keyboards.count > 0 { app.staticTexts["Early-bird code applied."].tap() }
        sleep(1)
        shot("iap-3-earlybird")
    }
}
