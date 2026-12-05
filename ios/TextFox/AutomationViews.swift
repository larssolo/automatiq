import SwiftUI
import TextFoxCore

// Settings → Send automatically. iPhone apps can't send texts by themselves, but the Shortcuts app
// can. TextFox has a shared shortcut for each kind of trigger; this screen walks through turning each
// one on, one short step at a time, and ticks it off only when its own runs have proved it works
// (see AutoSetup in TextFoxCore).

/// iOS 27 can start a shortcut when an app's notification arrives, and a shared shortcut brings that
/// automation along: one shortcut then sends every TextFox text, at any time. Older iPhones need a
/// Time of Day automation per send time.
let supportsNotificationAutomation = ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27

extension AutoKind {
    /// The shared iCloud link. Each one carries its automation, switched off until the user turns it on.
    var shareURL: URL {
        switch self {
        case .send: URL(string: "https://www.icloud.com/shortcuts/bd729f7c85614a4c97a51749ab595421")!
        case .autoReply: URL(string: "https://www.icloud.com/shortcuts/4d8bf58d478a482b8f7e7e9e5b96c3b0")!
        case .charger: URL(string: "https://www.icloud.com/shortcuts/cc5a2c14a59a47328dc61c4569930419")!
        case .wifi: URL(string: "https://www.icloud.com/shortcuts/456fba812edb494ebf51002ea7d0cfb9")!
        case .bluetooth: URL(string: "https://www.icloud.com/shortcuts/19a5eb9fc5674e5e920599b091ac37eb")!
        }
    }

    var title: String {
        switch self {
        case .send: supportsNotificationAutomation ? "Scheduled and place texts" : "Scheduled texts"
        case .autoReply: "Auto-replies"
        case .charger: "Charging"
        case .wifi: "Wi-Fi"
        case .bluetooth: "Bluetooth"
        }
    }

    var icon: String {
        switch self {
        case .send: "clock"
        case .autoReply: "arrowshape.turn.up.left.fill"
        case .charger: "battery.100percent.bolt"
        case .wifi: "wifi"
        case .bluetooth: "antenna.radiowaves.left.and.right"
        }
    }

    var film: Film { self == .send ? .sendAutomatically : .otherTriggers }

    /// Whether a short live test can prove the automation (an auto-reply needs a real text).
    var testable: Bool {
        switch self {
        case .send: supportsNotificationAutomation
        case .autoReply: false
        case .charger, .wifi, .bluetooth: true
        }
    }

    /// Runs the shortcut by name and comes back to TextFox (textfox://setup/<kind>/ok|error|cancel).
    var runURL: URL {
        func enc(_ s: String) -> String {
            s.addingPercentEncoding(withAllowedCharacters: CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")) ?? s
        }
        let back = "textfox://setup/\(rawValue)/"
        return URL(string: "shortcuts://x-callback-url/run-shortcut?name=\(enc(shortcutName))"
                   + "&x-success=\(enc(back + "ok"))&x-error=\(enc(back + "error"))&x-cancel=\(enc(back + "cancel"))")!
    }
}

/// Which setup screen is open: the list of shortcuts, or the steps for one of them.
enum AutoSetupScreen: Identifiable, Hashable {
    case overview, kind(AutoKind)
    var id: String { if case .kind(let k) = self { k.rawValue } else { "overview" } }
}

/// How the setup screen's own run of a shortcut came back (Shortcuts' x-callback).
struct SetupReply: Equatable {
    enum Outcome: Equatable { case ok, notFound, failed(String), cancelled }
    let kind: AutoKind
    let outcome: Outcome
    let id = UUID()

    /// textfox://setup/<kind>/ok, …/cancel, or …/error?errorCode=4&errorMessage=… (4: no such shortcut).
    init?(url: URL) {
        let parts = url.path.split(separator: "/").map(String.init)
        guard parts.count == 2, let kind = AutoKind(rawValue: parts[0]) else { return nil }
        self.kind = kind
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let code = query.first { $0.name == "errorCode" }?.value
        let message = query.first { $0.name == "errorMessage" }?.value ?? ""
        switch parts[1] {
        case "ok": outcome = .ok
        case "cancel": outcome = .cancelled
        default: outcome = code == "4" ? .notFound : .failed(message)
        }
    }
}

// MARK: - Settings section

/// Settings → Send automatically: how many shortcuts work, and the way into the setup screen.
struct AutomationSection: View {
    @Environment(MacroStore.self) private var store
    @Environment(AppState.self) private var app

    var body: some View {
        let setup = store.settings.autoSetup
        let working = AutoKind.allCases.filter { setup.status($0).isWorking }
        let missing = AutoKind.allCases.filter { !setup.status($0).isWorking && store.needs($0) }
        VStack(alignment: .leading, spacing: 12) {
            Hint("Apple only lets the Shortcuts app send texts by itself. TextFox has a ready-made shortcut for each kind of macro: turn each one on once.")
            Button { app.autoSetupScreen = .overview } label: {
                HStack(spacing: 12) {
                    Image(systemName: working.count == AutoKind.allCases.count ? "checkmark.circle.fill"
                          : missing.isEmpty ? "circle.dashed" : "exclamationmark.triangle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(!missing.isEmpty ? Brand.amber : working.isEmpty ? Brand.mute : Brand.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(working.count) of \(AutoKind.allCases.count) working").font(.sans(16, medium: true)).foregroundStyle(Brand.onSurface)
                        Text(missing.isEmpty ? "Tap to set up or check them"
                             : "Needed for your macros: \(missing.map(\.title).joined(separator: ", "))")
                            .font(.sans(13)).foregroundStyle(missing.isEmpty ? Brand.mute : Brand.amber)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(Brand.mute)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("autoSetupOpen")
        }
    }
}

extension MacroStore {
    /// Some live macro goes out through [kind]'s shortcut.
    func needs(_ kind: AutoKind) -> Bool {
        macros.contains { kind.needed(by: $0, notificationAutomation: supportsNotificationAutomation) }
    }
}

// MARK: - The list of shortcuts

struct AutoSetupSheet: View {
    let start: AutoSetupScreen
    @Environment(MacroStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var path: [AutoKind] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("TextFox writes the text, the Shortcuts app sends it. Each kind of macro has its own small shortcut. Turn it on once and it covers every macro of that kind. A green check means it has really run by itself.")
                        .font(.sans(15)).foregroundStyle(Brand.onSurface).fixedSize(horizontal: false, vertical: true)
                    ForEach(AutoKind.allCases) { kind in
                        NavigationLink(value: kind) { AutoKindRow(kind: kind) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("auto-\(kind.rawValue)")
                    }
                    Hint("You still get a notification for each scheduled text. If Shortcuts couldn't send it, tap the notification to read, edit and send it yourself.")
                }
                .padding(18)
            }
            .background(Brand.sheet)
            .navigationTitle("Send automatically")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .navigationDestination(for: AutoKind.self) { AutoSetupSteps(kind: $0) }
        }
        .onAppear { if case .kind(let k) = start, path.isEmpty { path = [k] } }
    }
}

/// One shortcut in the list: its check, what's known, and what to do next.
struct AutoKindRow: View {
    let kind: AutoKind
    @Environment(MacroStore.self) private var store

    var body: some View {
        let status = store.settings.autoSetup.status(kind)
        let needed = store.needs(kind)
        HStack(spacing: 12) {
            AutoCheck(status: status, needed: needed)
            VStack(alignment: .leading, spacing: 3) {
                Label(kind.title, systemImage: kind.icon).font(.sans(16, medium: true)).foregroundStyle(Brand.onSurface)
                Text(statusText(status)).font(.sans(13)).foregroundStyle(status.isWorking ? Brand.green : needed ? Brand.amber : Brand.mute)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if status.isWorking {
                Image(systemName: "chevron.right").foregroundStyle(Brand.mute)
            } else {
                Text(status == .notSetUp ? "Turn on" : "Finish")
                    .font(.sans(14, medium: true)).foregroundStyle(.black)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Capsule().fill(Brand.green))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LeafShape().fill(Color(hex: 0x232325)))
        .contentShape(Rectangle())
    }

    private func statusText(_ status: AutoStatus) -> String {
        switch status {
        case .working(let last): return "Working · last ran \(formatLastRun(last))"
        case .notSetUp: return store.needs(kind) ? "Not set up · your macros need it" : "Not set up"
        case .allowed:
            switch kind {
            case .autoReply: return "Allowed · turns green with the first text it answers"
            case .send where !supportsNotificationAutomation: return "Allowed · add an automation for each send time"
            default: return "Allowed · switch on its automation and test it"
            }
        }
    }
}

/// The round status mark: green check (working), amber (needed but not working), grey (not yet).
struct AutoCheck: View {
    let status: AutoStatus
    var needed = false

    var body: some View {
        ZStack {
            Circle().fill(status.isWorking ? Brand.green : needed ? Brand.amber.opacity(0.2) : Color.white.opacity(0.08))
            if status.isWorking {
                Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.black)
            } else if status == .allowed {
                Image(systemName: "ellipsis").font(.system(size: 13, weight: .bold)).foregroundStyle(needed ? Brand.amber : Brand.mute)
            } else if needed {
                Image(systemName: "exclamationmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Brand.amber)
            }
        }
        .frame(width: 28, height: 28)
        .accessibilityLabel(status.isWorking ? "Working" : status == .allowed ? "Allowed" : "Not set up")
    }
}

// MARK: - The steps for one shortcut

/// Turns one shortcut on, one step at a time: get it, allow it, switch on its automation, test it.
/// Each step moves on by itself as soon as TextFox sees the proof.
struct AutoSetupSteps: View {
    let kind: AutoKind
    @Environment(MacroStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.scenePhase) private var phase
    @Environment(\.dismiss) private var dismiss
    @State private var step: Step = .get
    @State private var openedGet = false
    @State private var pingAt: Double?
    @State private var note: (text: String, error: Bool)?
    @State private var timeSheet: String?

    enum Step: Hashable { case get, allow, switchOn, test, waitForText, times, done }

    private var steps: [Step] {
        var s: [Step] = [.get, .allow]
        if kind == .send && !supportsNotificationAutomation { return s + [.times] }
        s.append(.switchOn)
        s.append(kind.testable ? .test : .waitForText)
        return s
    }

    private var record: AutoRecord { store.settings.autoSetup[kind] }

    /// The latest live test proved the automation starts by itself.
    private var testPassed: Bool {
        let s = store.settings
        if kind == .send { return (s.autoTestPassedAt ?? 0) >= (s.autoTestAt ?? .infinity) }
        return s.autoSetup.testPassed(kind)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label(kind.shortcutName, systemImage: kind.icon).font(.mono(14, medium: true)).foregroundStyle(Brand.onSurface)
                    Spacer()
                    FilmButton(film: kind.film)
                }
                if step == .done {
                    doneView
                } else {
                    progress
                    stepView
                }
                if let note {
                    Label(note.text, systemImage: note.error ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.sans(14)).foregroundStyle(note.error ? Brand.amber : Brand.green)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("autoNote")
                }
            }
            .padding(18)
        }
        .background(Brand.sheet)
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: pickStep)
        .onDisappear {
            store.settings.autoSetup.endTest(kind, at: Date().timeIntervalSince1970)
            if let p = pingAt, (record.ranAt ?? 0) < p { store.settings.autoSetup.cancelPing(kind) }
        }
        // The proof arrives from the shortcut's own run (see the Shortcuts actions in Intents.swift).
        .onChange(of: record) { _, r in advance(on: r) }
        .onChange(of: store.settings.autoTestPassedAt) { advance(on: record) }
        .onChange(of: app.setupReply) { _, reply in if let reply, reply.kind == kind { handle(reply) } }
        .onChange(of: phase) { _, p in
            // Back from Shortcuts after Get: the shortcut should be there now.
            if p == .active && step == .get && openedGet { openedGet = false; go(.allow) }
        }
        .sheet(item: Binding(get: { timeSheet.map(IdentifiedString.init) }, set: { timeSheet = $0?.value })) { t in
            AutomationStepsView(title: "Automation at \(t.value)", steps: timeSteps(t.value)) { timeSheet = nil }
        }
    }

    /// Start where the proof so far leaves off.
    private func pickStep() {
        switch store.settings.autoSetup.status(kind) {
        case .working: step = .done
        case .allowed: step = kind == .send && !supportsNotificationAutomation ? .times : .switchOn
        case .notSetUp: step = .get
        }
    }

    private func go(_ s: Step) {
        withAnimation(.easeInOut(duration: 0.2)) { step = s }
    }

    private func advance(on r: AutoRecord) {
        if let p = pingAt, let ran = r.ranAt, ran >= p, step == .allow {
            pingAt = nil
            note = ("Allowed. TextFox can run in this shortcut.", false)
            go(steps.contains(.switchOn) ? .switchOn : .times)
        }
        if testPassed && step == .test {
            note = nil
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            go(.done)
        } else if r.workingAt != nil && [.switchOn, .waitForText, .times].contains(step) {
            note = nil
            go(.done)
        }
    }

    private func handle(_ reply: SetupReply) {
        app.setupReply = nil
        switch reply.outcome {
        case .ok:
            // Reached TextFox: `advance` has already moved on. Otherwise the shortcut isn't the shared one.
            if let p = pingAt, (record.ranAt ?? 0) < p {
                note = ("\(kind.shortcutName) ran but never reached TextFox. Delete it in Shortcuts and get it again in step 1.", true)
            }
        case .notFound:
            note = ("\(kind.shortcutName) isn't in Shortcuts yet. Get it first.", true)
            go(.get)
        case .failed:
            note = ("It stopped before it reached TextFox. If iPhone asked, tap Allow, then run it again.", true)
        case .cancelled:
            note = ("Stopped. Tap Run it once to try again.", true)
        }
        pingAt = nil
    }

    // MARK: Steps

    private var progress: some View {
        let n = (steps.firstIndex(of: step) ?? 0) + 1
        return HStack(spacing: 6) {
            ForEach(Array(steps.enumerated()), id: \.offset) { i, _ in
                Capsule().fill(i < n ? Brand.green : Color.white.opacity(0.15)).frame(height: 4)
            }
        }
        .overlay(alignment: .topTrailing) {
            Text("Step \(n) of \(steps.count)").font(.mono(11)).foregroundStyle(Brand.mute).offset(y: 10)
        }
        .padding(.bottom, 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(n) of \(steps.count)")
    }

    @ViewBuilder private var stepView: some View {
        switch step {
        case .get:
            card("Get the shortcut", "Opens Shortcuts. Tap **Add Shortcut**, then come back here.") {
                primary("Get \(kind.shortcutName)", id: "autoGet") {
                    note = nil
                    openedGet = true
                    UIApplication.shared.open(kind.shareURL)
                }
                secondary("I already have it") { note = nil; go(.allow) }
            }
        case .allow:
            card("Allow it once", allowText) {
                primary(pingAt == nil ? "Run it once" : "Run it again", id: "autoAllow") { runOnce() }
                if pingAt != nil {
                    Label("Waiting for Shortcuts…", systemImage: "hourglass").font(.sans(14)).foregroundStyle(Brand.mute)
                }
                secondary("Back") { go(.get) }
            }
        case .switchOn:
            card("Switch on its automation", switchOnText) {
                primary("Open Shortcuts", id: "autoOpenShortcuts") {
                    if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
                }
                secondary(kind.testable ? "It's on — test it" : "It's on") { note = nil; go(kind.testable ? .test : .waitForText) }
            }
        case .test:
            card("Test it", testText) { testControls }
        case .waitForText:
            card("Done for now", "An auto-reply can't be tested on its own. The check turns green by itself the first time a text arrives from the sender you picked, and TextFox answers it.") {
                primary("OK", id: "autoOK") { dismiss() }
                secondary("Back") { go(.switchOn) }
            }
        case .times:
            card("One automation per send time", "iPhone before iOS 27 starts shortcuts at set times. In **Shortcuts → Automation**, add one **Time of Day** automation for each time below. Each gets a check the first time it has run by itself.") {
                timesList
            }
        case .done:
            EmptyView()
        }
    }

    private var allowText: String {
        var t = "TextFox runs the shortcut once, so iPhone can ask whether it may run TextFox's actions. Tap **Allow**."
        if kind == .wifi { t += " It may also ask to share the Wi-Fi name: tap **Always Allow**." }
        return t + " Nothing is sent, and you come straight back here."
    }

    private var switchOnText: String {
        let open = "Shared shortcuts always arrive switched off. In Shortcuts, tap **Library**, then **Automation**."
        switch kind {
        case .send: return "\(open) Find **When I get a notification from TextFox** and turn its switch on."
        case .autoReply: return "In Shortcuts, tap **Library**, then **Automation**, and tap **When I get a message** (it says **Finish Setting Up**). Choose **Sender**, or **Message Contains** and a word: iPhone needs one of them. Then turn its switch on."
        case .charger: return "\(open) Find the charger one (it runs **TextFox Charger**) and turn its switch on."
        case .wifi: return "\(open) Find the Wi-Fi one (it runs **TextFox Wi-Fi**) and turn its switch on."
        case .bluetooth: return "\(open) Find the Bluetooth one (it runs **TextFox Bluetooth**) and turn its switch on."
        }
    }

    private var testText: String {
        switch kind {
        case .send: "Tap **Test**, then lock your iPhone. A test notification comes in 20 seconds, and the shortcut should start by itself. Nothing is sent."
        case .charger: "Tap **Start test**, then plug in your charger, or unplug it. Nothing is sent during the test."
        case .wifi: "Tap **Start test**, then turn Wi-Fi off and on again in Control Center. Nothing is sent during the test."
        case .bluetooth: "Tap **Start test**, then connect your headphones, a speaker or your car, or disconnect them. (iPhone apps only see Bluetooth audio.) Nothing is sent during the test."
        case .autoReply: ""
        }
    }

    /// The live test: send uses TextFox's test notification; the others a two-minute window.
    @ViewBuilder private var testControls: some View {
        let s = store.settings
        if kind == .send {
            primary("Test", id: "autoTest") {
                note = nil
                Task {
                    await Scheduler.scheduleAutoTest(store)
                    app.show("Lock your iPhone now — the test comes in 20 seconds")
                }
            }
            if let at = s.autoTestAt {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let waiting = ctx.date.timeIntervalSince1970 - at < Scheduler.autoTestDelay + 60
                    testLine(waiting: waiting, left: at + Scheduler.autoTestDelay + 60 - ctx.date.timeIntervalSince1970)
                }
            }
        } else {
            primary(s.autoSetup[kind].testFrom == nil ? "Start test" : "Test again", id: "autoTest") {
                note = nil
                store.settings.autoSetup.startTest(kind, at: Date().timeIntervalSince1970)
            }
            if let from = s.autoSetup[kind].testFrom, let until = s.autoSetup[kind].testUntil {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let now = ctx.date.timeIntervalSince1970
                    testLine(waiting: now >= from && now < until, left: until - now)
                }
            }
        }
        secondary("Back") { go(.switchOn) }
    }

    private func testLine(waiting: Bool, left: Double) -> some View {
        Group {
            if testPassed {
                Label("Passed: it started by itself", systemImage: "checkmark.circle.fill").foregroundStyle(Brand.green)
            } else if waiting {
                Label("Waiting for \(kind.shortcutName) to start by itself… \(Int(max(left, 0)) / 60):\(String(format: "%02d", Int(max(left, 0)) % 60))",
                      systemImage: "hourglass")
                    .foregroundStyle(Brand.mute)
            } else {
                Label("It didn't start by itself. Check that its switch is on (step 3), then test again.", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Brand.amber)
            }
        }
        .font(.sans(14))
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("autoTestStatus")
    }

    /// Before iOS 27: one Time of Day automation per send time, each ticked off once it has run.
    @ViewBuilder private var timesList: some View {
        let times = automationTimes(store.macros)
        if times.isEmpty {
            Hint("Make a scheduled text macro first; its time shows up here.")
        } else {
            ForEach(times, id: \.self) { t in
                HStack(spacing: 10) {
                    Text(t).font(.mono(15, medium: true)).foregroundStyle(Brand.onSurface)
                    let names = store.macros.filter { $0.sendsText && $0.scheduledTime == t }.map(\.name)
                    Text(names.joined(separator: ", ")).font(.sans(13)).foregroundStyle(Brand.mute).lineLimit(1)
                    Spacer()
                    if let last = store.settings.automatedTimes[t] {
                        Label("Ran \(formatLastRun(Date(timeIntervalSince1970: last)))", systemImage: "checkmark.circle.fill")
                            .font(.sans(13)).foregroundStyle(Brand.green)
                    } else {
                        Button("Add") { timeSheet = t }.font(.sans(14, medium: true)).foregroundStyle(Brand.green)
                    }
                }
            }
            Hint("All macros at the same time share one automation. Days, every-other-week and end dates are handled by TextFox.")
        }
    }

    @ViewBuilder private var doneView: some View {
        let status = store.settings.autoSetup.status(kind)
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 64)).foregroundStyle(Brand.green)
            Text("\(kind.shortcutName) works").font(.sans(22, medium: true)).foregroundStyle(Brand.onSurface)
            if case .working(let last) = status {
                Text("It last started by itself \(formatLastRun(last)).").font(.sans(15)).foregroundStyle(Brand.mute)
            }
            Text(doneText).font(.sans(14)).foregroundStyle(Brand.mute).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            primary("Done", id: "autoDone") { dismiss() }
            if kind.testable { secondary("Test again") { go(.test) } }
            secondary("Set it up again") { go(.get) }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
        .accessibilityIdentifier("autoWorks")
    }

    private var doneText: String {
        switch kind {
        case .send: "Your scheduled texts now go out by themselves. If one ever doesn't, its notification lets you send it with a tap."
        case .autoReply: "Texts from the sender you picked get your auto-reply macros' answers."
        case .charger: "Every charging macro now runs by itself."
        case .wifi: "Every Wi-Fi macro now runs by itself."
        case .bluetooth: "Every Bluetooth macro now runs by itself."
        }
    }

    /// The setup run: Shortcuts runs the shortcut once (iPhone asks to Allow), TextFox's action sees
    /// it's the setup run and gives back nothing, and Shortcuts comes back here.
    private func runOnce() {
        note = nil
        let now = Date().timeIntervalSince1970
        pingAt = now
        store.settings.autoSetup.startPing(kind, at: now)
        UIApplication.shared.open(kind.runURL) { opened in
            if !opened {
                store.settings.autoSetup.cancelPing(kind)
                pingAt = nil
                note = ("Couldn't open Shortcuts. Is the Shortcuts app installed?", true)
            }
        }
    }

    // MARK: Pieces

    private func card(_ title: String, _ text: String, @ViewBuilder controls: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.sans(20, medium: true)).foregroundStyle(Brand.onSurface)
            Text(LocalizedStringKey(text)).font(.sans(15)).foregroundStyle(Brand.onSurface.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
            controls()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .transition(.opacity)
    }

    private func primary(_ title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.sans(16, medium: true)).foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 50).background(Capsule().fill(Brand.green))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func secondary(_ title: String, action: @escaping () -> Void) -> some View {
        // Same size as the primary button, outlined, so both read as buttons.
        Button(action: action) {
            Text(title).font(.sans(16, medium: true)).foregroundStyle(Brand.green)
                .frame(maxWidth: .infinity, minHeight: 50)
                .overlay(Capsule().stroke(Brand.green.opacity(0.6), lineWidth: 1.5))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func timeSteps(_ t: String) -> [String] {
        [
            "Open **Shortcuts** → **Automation** → **+** → **Time of Day**.",
            "Set the time to **\(t)** and **Daily**. Choose **Run Immediately** and tap **Next**.",
            "Under **My Shortcuts**, pick **TextFox Send**. That's it.",
            "The next time it runs, \(t) gets a green tick here.",
        ]
    }
}

private struct IdentifiedString: Identifiable {
    let value: String
    var id: String { value }
}

// MARK: - In the editor

/// Under a macro's trigger: whether its shortcut works, and a way to turn it on.
struct AutoStatusLine: View {
    let kind: AutoKind
    @Environment(MacroStore.self) private var store
    @Environment(AppState.self) private var app

    var body: some View {
        let status = store.settings.autoSetup.status(kind)
        HStack(spacing: 8) {
            AutoCheck(status: status, needed: !status.isWorking).scaleEffect(0.8)
            Text(status.isWorking ? "Sends by itself through \(kind.shortcutName)"
                 : status == .allowed ? "\(kind.shortcutName) isn't switched on yet" : "Needs the \(kind.shortcutName) shortcut")
                .font(.sans(13)).foregroundStyle(status.isWorking ? Brand.green : Brand.mute)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            if !status.isWorking {
                Button(status == .notSetUp ? "Turn on" : "Finish") { app.autoSetupScreen = .kind(kind) }
                    .font(.sans(14, medium: true)).foregroundStyle(Brand.green)
                    .accessibilityIdentifier("autoLine-\(kind.rawValue)")
            }
        }
    }
}

// MARK: - Shared steps sheet

/// Numbered steps with a button that opens Shortcuts.
struct AutomationStepsView: View {
    let title: String
    let steps: [String]
    let close: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(i + 1)").font(.mono(13, medium: true)).foregroundStyle(.black)
                                .frame(width: 22, height: 22).background(Circle().fill(Brand.green))
                            Text(LocalizedStringKey(step)).font(.sans(15)).foregroundStyle(Brand.onSurface)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Button {
                        if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
                    } label: {
                        Text("Open Shortcuts").font(.sans(16, medium: true)).foregroundStyle(.black)
                            .frame(maxWidth: .infinity, minHeight: 50).background(Capsule().fill(Brand.green))
                    }
                    .padding(.top, 6)
                }
                .padding(18)
            }
            .background(Brand.sheet)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", action: close) } }
        }
    }
}
