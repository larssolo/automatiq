import AppIntents
import AVFoundation
import Foundation
import UIKit
import TextFoxCore
import UserNotifications

// The actions TextFox gives the Shortcuts app. A Shortcuts automation ("Every day at 8:00",
// "When I get a message from…") can run them and pass the text to Shortcuts' own Send Message,
// which sends without asking — the way to fully automatic texts on iPhone.

/// "Get TextFox Message": the macro's text with the variables filled in for now.
struct GetMessageIntent: AppIntent {
    static let title: LocalizedStringResource = "Get TextFox Message"
    static let description = IntentDescription("Gives the message of a TextFox macro, with the date, time and other variables filled in. Pass it to Send Message.")

    @Parameter(title: "Macro") var macro: MacroEntity

    static var parameterSummary: some ParameterSummary { Summary("Get the message of \(\.$macro)") }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        guard let m = MacroStore.shared.macro(id: macro.id) else { throw IntentError.macroGone }
        guard Purchases.shared.access.canRun else { throw IntentError.locked }
        let store = MacroStore.shared
        let (text, note) = await AI.text(for: m)
        // Run by the "TextFox Send" shortcut: the line for that planned send (or arrival) says it went out.
        let now = Date()
        var fireId: String?
        if let claim = store.settings.automationClaims[m.id] {
            store.settings.automationClaims[m.id] = nil
            if now.timeIntervalSince1970 - claim.at < 600 { fireId = claim.fireId }
        }
        if fireId == nil { fireId = dueForAutomation([m], now: now).first?.id }
        let what = fireId == nil ? "Handed to Shortcuts" : "Sent automatically by Shortcuts"
        store.record(m, status: .success, text: text, detail: [what, note].compactMap { $0 }.joined(separator: " · "), fireId: fireId)
        if fireId != nil { await Scheduler.replan(store) }
        return .result(value: text)
    }
}

/// "Get Due TextFox Macros": the texts to send now. The "TextFox Send" shortcut runs it and sends each
/// one. It starts either from a TextFox notification (iOS 27's notification automation, one for
/// everything) or from a Time of Day automation (one per send time, on older iPhones).
struct GetDueMacrosIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Due TextFox Macros"
    static let description = IntentDescription("Gives the TextFox texts that are due now: scheduled ones within half an hour, and place macros you just arrived at or left. Repeat with each: get its message and recipients and send it.")

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[MacroEntity]> {
        let store = MacroStore.shared
        let now = Date()
        let center = UNUserNotificationCenter.current()
        let delivered = await center.deliveredNotifications()
        // The TextFox notifications shown in the last two minutes: the one that started this run, if any.
        let recent = delivered.filter {
            now.timeIntervalSince($0.date) < 120 && ($0.request.identifier.hasPrefix("fire:") || $0.request.identifier.hasPrefix("loc:"))
        }
        // Settings' test notification started this run: the automation works without a tap. Nothing is sent for it.
        // (One left over from a test that didn't start the shortcut proves nothing; it's only cleared.)
        let allTests = delivered.filter { $0.request.identifier.hasPrefix(Scheduler.autoTestPrefix) }
        let tests = allTests.filter { now.timeIntervalSince($0.date) < 120 }
        let time = recent.isEmpty ? automationTime(at: now, among: automationTimes(store.macros)) : nil
        // The setup screen's own run (for iPhone's Allow question) gets nothing back, so nothing is sent.
        // Started by a TextFox notification (iOS 27) or, before that, by a Time of Day automation.
        let automatic = !recent.isEmpty || !tests.isEmpty || (!supportsNotificationAutomation && time != nil)
        let mode = store.settings.autoSetup.run(.send, at: now.timeIntervalSince1970, automatic: automatic)
        guard mode.sends else { return .result(value: []) }
        guard Purchases.shared.access.canRun else { throw IntentError.locked }
        store.settings.lastAutomationRunAt = now.timeIntervalSince1970
        if !tests.isEmpty { store.settings.autoTestPassedAt = now.timeIntervalSince1970 }
        center.removeDeliveredNotifications(withIdentifiers: allTests.map(\.request.identifier))
        if !recent.isEmpty {
            store.settings.notificationAutomationAt = now.timeIntervalSince1970
        } else if let time {
            store.settings.automatedTimes[time] = now.timeIntervalSince1970
        }
        // Sent already, or being sent by a run that's still going (two notifications at the same time
        // each start the shortcut; each macro goes out once).
        let sent = Set(store.log.filter { $0.status == .success }.compactMap(\.fireId))
            .union(store.settings.automationClaims.values.filter { now.timeIntervalSince1970 - $0.at < 600 }.map(\.fireId))
        var due: [(macro: Macro, fireId: String, notification: String)] = dueForAutomation(store.macros, now: now)
            .filter { !sent.contains($0.id) }
            .compactMap { f in store.macro(id: f.macroId).map { ($0, f.id, f.id) } }
        // Place macros: iOS shows their notification on arrival or departure; that's the moment to send.
        for n in recent where n.request.identifier.hasPrefix("loc:") {
            guard let id = n.request.content.userInfo["macroId"] as? String, let m = store.macro(id: id),
                  m.enabled, m.actionType == .sms, !m.recipients.isEmpty, !due.contains(where: { $0.macro.id == id }) else { continue }
            let fireId = "arrive:\(id):\(Int64(n.date.timeIntervalSince1970))"
            if !sent.contains(fireId) { due.append((m, fireId, n.request.identifier)) }
        }
        for d in due { store.settings.automationClaims[d.macro.id] = AutomationClaim(fireId: d.fireId, at: now.timeIntervalSince1970) }
        // Shortcuts sends these, so their notifications (waiting, or already shown) go away.
        center.removePendingNotificationRequests(withIdentifiers: due.map(\.fireId).filter { $0.hasPrefix("fire:") })
        center.removeDeliveredNotifications(withIdentifiers: due.map(\.notification))
        // A first run turns the notifications into "sending automatically" ones (or backups).
        if due.isEmpty { await Scheduler.replan(store) }
        return .result(value: due.map { MacroEntity($0.macro) })
    }
}

/// "Get TextFox Recipients": the macro's phone numbers, for Send Message's recipients.
struct GetRecipientsIntent: AppIntent {
    static let title: LocalizedStringResource = "Get TextFox Recipients"
    static let description = IntentDescription("Gives the phone numbers a TextFox macro sends to.")

    @Parameter(title: "Macro") var macro: MacroEntity

    static var parameterSummary: some ParameterSummary { Summary("Get the recipients of \(\.$macro)") }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[String]> {
        guard let m = MacroStore.shared.macro(id: macro.id) else { throw IntentError.macroGone }
        return .result(value: m.recipients)
    }
}

/// "TextFox Auto-Reply": the reply for an incoming text, or nothing when no auto-reply macro matches
/// (or quiet hours are on). Use it in a "When I get a message" automation.
struct AutoReplyIntent: AppIntent {
    static let title: LocalizedStringResource = "Get TextFox Auto-Reply"
    static let description = IntentDescription("Gives the reply for an incoming message from your TextFox auto-reply macros. Empty when none matches, so you can check it with If.")

    // A default, so a run without a message (the setup screen's) doesn't stop to ask for a sender.
    @Parameter(title: "Sender", default: "") var sender: String
    @Parameter(title: "Message", default: "") var message: String

    static var parameterSummary: some ParameterSummary { Summary("Get the reply to \(\.$message) from \(\.$sender)") }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let store = MacroStore.shared
        // Only a real incoming text has a sender: that run shows the automation started it by itself.
        // The setup screen's run gets nothing back, and the shortcut's "If" then sends nothing.
        let automatic = !sender.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard store.settings.autoSetup.run(.autoReply, at: Date().timeIntervalSince1970, automatic: automatic).sends else {
            return .result(value: "")
        }
        guard Purchases.shared.access.canRun else { return .result(value: "") }
        guard let m = Macro.replyMacro(in: store.macros, sender: sender, body: message) else { return .result(value: "") }
        let s = store.settings
        let minute = Calendar.current.component(.hour, from: Date()) * 60 + Calendar.current.component(.minute, from: Date())
        if s.quietHoursEnabled && isWithinQuietHours(minute, start: s.quietStart, end: s.quietEnd) {
            store.record(m, status: .pending, text: m.messageBody, detail: "Quiet hours — not answered")
            return .result(value: "")
        }
        let (text, note) = await AI.reply(for: m, sender: sender, incoming: message)
        store.record(m, status: .success, text: text,
                     detail: ["Reply to \(maskPhone(sender)) handed to Shortcuts", note].compactMap { $0 }.joined(separator: " · "))
        return .result(value: text)
    }
}

/// Which shared shortcut is asking: they start on plugging in, on Wi-Fi and on Bluetooth changes.
enum StateTriggerKind: String, AppEnum {
    case charger, wifi, bluetooth

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Trigger"
    static let caseDisplayRepresentations: [StateTriggerKind: DisplayRepresentation] = [
        .charger: "Charger", .wifi: "Wi-Fi", .bluetooth: "Bluetooth",
    ]

    var triggerType: TriggerType {
        switch self {
        case .charger: .charging
        case .wifi: .wifi
        case .bluetooth: .bluetooth
        }
    }

    var autoKind: AutoKind {
        switch self {
        case .charger: .charger
        case .wifi: .wifi
        case .bluetooth: .bluetooth
        }
    }
}

/// "Get TextFox Trigger Macros": the texts to send now that the charger, Wi-Fi or a Bluetooth device
/// changed. TextFox compares what's connected with the last run, so one shortcut per kind covers every
/// macro. Reminders and webhooks run right here; the texts come back for Send Message.
struct GetTriggerMacrosIntent: AppIntent {
    static let title: LocalizedStringResource = "Get TextFox Trigger Macros"
    static let description = IntentDescription("Gives the TextFox texts to send now that the charger, Wi-Fi or a Bluetooth device connected or disconnected. For Wi-Fi, pass the network name from Get Network Details. Repeat with each: get its message and recipients and send it.")

    @Parameter(title: "Trigger") var kind: StateTriggerKind
    @Parameter(title: "Network", default: "") var network: String

    static var parameterSummary: some ParameterSummary {
        Switch(\.$kind) {
            Case(.wifi) { Summary("Get the TextFox \(\.$kind) macros for \(\.$network)") }
            DefaultCase { Summary("Get the TextFox \(\.$kind) macros") }
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[MacroEntity]> {
        let store = MacroStore.shared
        let now = Self.connected(kind, network: network)
        let was = store.settings.stateSeen[kind.rawValue].map(Set.init)
        let change = StateChange(was: was, now: now)
        // Started by a real change (not by hand with nothing changed): the automation is switched on.
        let automatic = change.wasKnown && !(change.connected.isEmpty && change.disconnected.isEmpty)
        let mode = store.settings.autoSetup.run(kind.autoKind, at: Date().timeIntervalSince1970, automatic: automatic)
        // The setup screen's run and live tests note what's connected but run nothing, so nothing is sent.
        guard mode.sends else {
            store.settings.stateSeen[kind.rawValue] = now.sorted()
            store.settings.stateRunAt[kind.rawValue] = Date().timeIntervalSince1970
            return .result(value: [])
        }
        guard Purchases.shared.access.canRun else { throw IntentError.locked }
        store.settings.stateSeen[kind.rawValue] = now.sorted()
        store.settings.stateRunAt[kind.rawValue] = Date().timeIntervalSince1970
        let firing = macrosFiring(store.macros, trigger: kind.triggerType, change: change)
        #if DEBUG
        // Fejlsøgning: what this run saw, in Documents/trigger-debug.txt (read over the cable).
        let line = "\(Date()) kind=\(kind.rawValue) network='\(network)' now=\(now.sorted()) was=\(was.map { $0.sorted().description } ?? "nil") macros=\(store.macros.filter { $0.triggerType == kind.triggerType }.map { "\($0.name)/\($0.enabled)/\($0.triggerOnConnect)" }) firing=\(firing.map(\.name)) battery=\(UIDevice.current.batteryState.rawValue)\n"
        let file = URL.documentsDirectory.appendingPathComponent("trigger-debug.txt")
        if let h = try? FileHandle(forWritingTo: file) { h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close() }
        else { try? line.write(to: file, atomically: true, encoding: .utf8) }
        #endif
        var texts: [MacroEntity] = []
        for m in firing {
            switch m.actionType {
            case .sms where !m.recipients.isEmpty: texts.append(MacroEntity(m))
            case .reminder: await AppState.shared.remind(m)
            case .webhook: await AppState.shared.callWebhook(m)
            default: store.record(m, status: .failed, text: m.messageBody, detail: "iPhone apps can't do this")
            }
        }
        return .result(value: texts)
    }

    /// What's connected now: "power" while charging, the Wi-Fi network, the Bluetooth audio devices.
    @MainActor
    static func connected(_ kind: StateTriggerKind, network: String) -> Set<String> {
        switch kind {
        case .charger:
            UIDevice.current.isBatteryMonitoringEnabled = true
            let state = UIDevice.current.batteryState
            return state == .charging || state == .full ? ["power"] : []
        case .wifi:
            let name = network.trimmingCharacters(in: .whitespacesAndNewlines)
            return name.isEmpty ? [] : [name]
        case .bluetooth:
            // Apps can only see Bluetooth audio: car kits, headphones and speakers.
            let wireless: Set<AVAudioSession.Port> = [.bluetoothA2DP, .bluetoothHFP, .bluetoothLE, .carAudio]
            let route = AVAudioSession.sharedInstance().currentRoute
            return Set((route.outputs + route.inputs).filter { wireless.contains($0.portType) }.map(\.portName))
        }
    }
}

/// "Run TextFox Macro": opens TextFox and runs the macro (for SMS: the finished message, ready to send).
struct RunMacroIntent: AppIntent {
    static let title: LocalizedStringResource = "Run TextFox Macro"
    static let description = IntentDescription("Opens TextFox with the macro's message ready to send.")
    static let openAppWhenRun = true

    @Parameter(title: "Macro") var macro: MacroEntity

    static var parameterSummary: some ParameterSummary { Summary("Run \(\.$macro)") }

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let m = MacroStore.shared.macro(id: macro.id) else { throw IntentError.macroGone }
        AppState.shared.tab = .macros
        AppState.shared.run(m)
        return .result()
    }
}

enum IntentError: Error, CustomLocalizedStringResourceConvertible {
    case macroGone, locked
    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .macroGone: "That macro no longer exists in TextFox."
        case .locked: "TextFox's free trial isn't running. Open TextFox to start it or unlock."
        }
    }
}

struct TextFoxShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: RunMacroIntent(), phrases: ["Run \(\.$macro) in \(.applicationName)", "\(.applicationName) \(\.$macro)"],
                    shortTitle: "Run Macro", systemImageName: "bolt.fill")
        AppShortcut(intent: GetMessageIntent(), phrases: ["Get the \(.applicationName) message"],
                    shortTitle: "Get Message", systemImageName: "text.bubble")
    }

    static let shortcutTileColor = ShortcutTileColor.lime
}
