import Foundation
import MessageUI
import Observation
import SwiftUI
import TextFoxCore
import UserNotifications
import UIKit
import WidgetKit

/// A short message at the bottom of the screen, optionally with an action (Undo).
struct Toast: Identifiable, Equatable {
    let id = UUID()
    let text: String
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil
    static func == (a: Toast, b: Toast) -> Bool { a.id == b.id }
}

/// Screen-level state shared by the tabs: the toast and the Messages sheet.
@MainActor @Observable
final class AppState {
    static let shared = AppState(store: .shared)
    let store: MacroStore
    var toast: Toast?
    var outgoing: OutgoingMessage?
    var tab: Tab = .macros
    /// Whether TextFox may show notifications; scheduled macros need it.
    var notificationStatus: UNAuthorizationStatus = .notDetermined
    /// The appearance; changing it re-renders every screen and the widget.
    var look = Look.current {
        didSet { Look.save(look); WidgetCenter.shared.reloadAllTimelines() }
    }
    /// The background while a slider is being dragged (committed to `look` on release).
    var previewLook: Look?
    /// The trial / unlock sheet.
    var showUnlock = false
    /// Debug: shows the widget's small and medium looks in a sheet.
    var showWidgetPreview = false
    /// Debug: a Paste button that saves the copied text to Documents/clip.txt (no paste prompt).
    var showPasteSaver = false
    /// The open macro editor, if any (set by the list, the + button and textfox:// links).
    var editor: EditorTarget?
    /// The Send automatically screen (the list of shortcuts, or one shortcut's steps), if open.
    var autoSetupScreen: AutoSetupScreen?
    /// How Shortcuts came back from the setup screen's own run of a shortcut.
    var setupReply: SetupReply?
    /// The open waiting-text card (from the Ready to send list or a tap on a send notification).
    var waiting: LogEntry?

    init(store: MacroStore) { self.store = store }

    /// textfox://new, textfox://edit/<macro id or name>, textfox://log, textfox://settings.
    func open(_ url: URL) {
        #if DEBUG
        NSLog("TFLINK open %@", url.absoluteString)
        #endif
        guard url.scheme == "textfox" else { return }
        let rest = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).removingPercentEncoding ?? ""
        switch url.host() {
        case "new": tab = .macros; editor = .new
        case "edit":
            if let m = store.macros.first(where: { $0.id == rest || $0.name.caseInsensitiveCompare(rest) == .orderedSame }) {
                tab = .macros; editor = .edit(m.id)
            }
        #if DEBUG
        case "test-fire":
            if let m = store.macros.first(where: { $0.id == rest || $0.name.caseInsensitiveCompare(rest) == .orderedSame }) {
                Task { await Scheduler.testFire(m) }
            }
        case "test-due":
            // A text due at the next whole minute, to see the TextFox Send shortcut start from its notification.
            let at = Date().addingTimeInterval(65)
            let c = Calendar.current.dateComponents([.hour, .minute], from: at)
            var m = store.macros.first { $0.name == "Automation test" }
                ?? Macro(name: "Automation test", triggerType: .scheduled, recipients: ["+4512345678"], messageBody: "Automation test at {time}")
            m.scheduledTime = String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
            m.enabled = true
            store.upsert(m)
            show("Automation test at \(m.scheduledTime ?? "")")
        case "test-waiting":
            // A text that came due ten minutes ago and waits in Ready to send.
            if let m = store.macros.first(where: { $0.id == rest || $0.name.caseInsensitiveCompare(rest) == .orderedSame }) {
                let at = Date().addingTimeInterval(-600)
                store.record(m, status: .pending, text: expandTemplate(m.messageBody, now: at, macroName: m.name, locale: Locale(identifier: "en_GB")),
                             detail: "Waiting for you — tap the notification to send", at: at, fireId: PlannedFire(macroId: m.id, at: at).id)
                updateBadge()
            }
        case "reset-trigger-state":
            // Forget what the charger, Wi-Fi and Bluetooth shortcuts saw last, so their next run counts as a change.
            store.settings.stateSeen = [:]
            show("Trigger state cleared")
        case "save-clipboard":
            // The copied text (e.g. a shortcut's iCloud link) into Documents/clip.txt, to read over the cable.
            showPasteSaver = true
        case "share-file":
            // A file copied into the app's Documents over the cable (e.g. a signed .shortcut), handed to
            // the share sheet so Shortcuts can import it.
            let file = URL.documentsDirectory.appendingPathComponent(rest)
            if FileManager.default.fileExists(atPath: file.path),
               let root = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first?.rootViewController {
                var top = root
                while let p = top.presentedViewController { top = p }
                top.present(UIActivityViewController(activityItems: [file], applicationActivities: nil), animated: true)
            } else { show("No file \(rest)") }
        case "widget-preview": showWidgetPreview = true
        case "unlock": showUnlock = true
        case "test-tap", "test-skip", "test-open":
            // What a tap on Send (or Skip, or the notification itself) does, without the lock screen.
            if let m = store.macros.first(where: { $0.id == rest || $0.name.caseInsensitiveCompare(rest) == .orderedSame }) {
                let at = m.nextFire() ?? Date()
                let action = switch url.host() {
                case "test-tap": Scheduler.sendAction
                case "test-skip": Scheduler.skipAction
                default: UNNotificationDefaultActionIdentifier
                }
                handle(NotificationTap(action: action,
                                       fireId: PlannedFire(macroId: m.id, at: at).id, macroId: m.id, at: at))
            }
        #endif
        case "setup":
            // Shortcuts coming back from the setup screen's run (x-success, x-error or x-cancel).
            // The run is over either way: a setup flag it didn't use mustn't catch a later real run.
            if let reply = SetupReply(url: url) {
                store.settings.autoSetup.cancelPing(reply.kind)
                setupReply = reply
            }
        case "run":
            // From the widget: run the macro (for SMS this opens the filled-in message).
            if let m = store.macro(id: rest) { tab = .macros; run(m) }
        case "log": tab = .log
        case "settings": tab = .settings
        default: tab = .macros
        }
    }

    func show(_ text: String, actionLabel: String? = nil, action: (() -> Void)? = nil) {
        let t = Toast(text: text, actionLabel: actionLabel, action: action)
        withAnimation(.spring(response: 0.35)) { toast = t }
        Task {
            try? await Task.sleep(for: .seconds(action == nil ? 2.5 : 5))
            if toast == t { withAnimation { toast = nil } }
        }
    }

    /// "Send now": opens the filled-in message for SMS, shows a reminder, or calls the webhook.
    func run(_ macro: Macro) {
        // After the trial (or before it's started) a run opens the unlock sheet instead.
        guard Purchases.shared.access.canRun else { showUnlock = true; return }
        switch macro.actionType {
        case .sms:
            if macro.recipients.isEmpty {
                show(macro.triggerType == .incoming ? "Auto-replies answer whoever texted you" : "Add a recipient first")
                return
            }
            compose(macro, at: Date(), fireId: nil)
        case .reminder:
            Task { await remind(macro) }
        case .webhook:
            Task { await callWebhook(macro) }
        case .sound:
            show("iPhone apps can't change the sound mode")
        }
    }

    /// Opens the Messages sheet with the macro's text (an AI variation when it's on).
    private func compose(_ macro: Macro, at: Date, fireId: String?) {
        Task {
            if macro.aiReplyEnabled && AI.ready { show("Writing AI message — \(macro.name)…") }
            let (text, note) = await AI.text(for: macro, at: at)
            var message = OutgoingMessage(macro: macro, body: text, fireId: fireId)
            message.note = note
            if note?.hasPrefix("AI ·") == true {
                message.aiText = text
                message.review = macro.aiSendMode == .approve
            }
            if OutgoingMessage.canSend {
                outgoing = message
            } else {
                store.record(macro, status: .failed, text: text,
                             detail: ["This device can't send text messages", note].compactMap { $0 }.joined(separator: " · "),
                             at: at, fireId: fireId)
                show("This device can't send texts — logged the message instead")
            }
        }
    }

    /// Send on a waiting text in the Ready to send list: the same as tapping its notification.
    func send(_ waiting: LogEntry) {
        guard let macro = store.macro(id: waiting.macroId) else { return }
        guard Purchases.shared.access.canRun else { showUnlock = true; return }
        guard waiting.reviewed == true else { compose(macro, at: waiting.at, fireId: waiting.fireId); return }
        // Edited or picked in the card: this exact text goes to Messages, no new AI text or review.
        var message = OutgoingMessage(macro: macro, body: waiting.text, fireId: waiting.fireId)
        let d = waiting.detail ?? ""
        message.note = d.hasPrefix("AI") || d.hasPrefix("Edited") ? d : nil
        if OutgoingMessage.canSend {
            outgoing = message
        } else {
            store.record(macro, status: .failed, text: waiting.text, detail: "This device can't send text messages",
                         at: waiting.at, fireId: waiting.fireId)
            show("This device can't send texts — logged the message instead")
        }
    }

    func skip(_ waiting: LogEntry) {
        guard let macro = store.macro(id: waiting.macroId) else { return }
        store.record(macro, status: .failed, text: waiting.text, detail: "Skipped", at: waiting.at, fireId: waiting.fireId)
        if let id = waiting.fireId { UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [id]) }
        updateBadge()
    }

    /// The app icon's number: how many texts are waiting to be sent.
    func updateBadge() {
        UNUserNotificationCenter.current().setBadgeCount(store.readyToSend().count)
    }

    func finishedSending(_ message: OutgoingMessage, _ result: MessageComposeResult) {
        outgoing = nil
        switch result {
        case .sent:
            store.record(message.macro, status: .success, text: message.body, detail: message.note, fireId: message.fireId)
            if let id = message.fireId { UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [id]) }
            updateBadge()
            show("Sent — \(message.macro.name)")
        case .failed:
            store.record(message.macro, status: .failed, text: message.body, detail: "Messages couldn't send it", fireId: message.fireId)
            show("Couldn't send — \(message.macro.name)")
        default:
            show("Not sent")
        }
    }

    // MARK: Scheduling

    /// Logs what came due while closed and plans the next notifications. Runs on open and after changes.
    func refreshSchedule() async {
        await Purchases.shared.load()
        notificationStatus = await Scheduler.authorization()
        let needs = store.macros.contains { $0.enabled && $0.triggerType == .scheduled }
        if needs && notificationStatus == .notDetermined {
            await Scheduler.requestPermission()
            notificationStatus = await Scheduler.authorization()
        }
        await Scheduler.catchUp(store)
        await Scheduler.replan(store)
        updateBadge()
    }

    /// A tap on a send notification. Tapping the notification itself (or Edit) opens the waiting text
    /// in its card, to read, edit or swap for a new AI suggestion first; Send goes straight to Messages
    /// and Skip logs it as skipped.
    func handle(_ tap: NotificationTap) {
        guard let id = tap.macroId, let macro = store.macro(id: id) else { return }
        let at = tap.at ?? Date()
        // A place notification repeats under one id; give each arrival its own log line.
        let fireId = tap.fireId.hasPrefix("loc:") ? "\(tap.fireId)@\(Int(Date().timeIntervalSince1970))" : tap.fireId
        let text = expandTemplate(macro.messageBody, now: at, macroName: macro.name, locale: Locale(identifier: "en_GB"))
        switch tap.action {
        case Scheduler.skipAction:
            store.record(macro, status: .failed, text: text, detail: "Skipped", at: at, fireId: fireId)
            UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [tap.fireId])
            updateBadge()
        case UNNotificationDismissActionIdentifier:
            break
        default:
            tab = .macros
            guard Purchases.shared.access.canRun else { showUnlock = true; return }
            switch macro.actionType {
            case .sms:
                // The waiting line the card edits; an edit saved earlier is kept.
                if !store.log.contains(where: { $0.fireId == fireId }) {
                    store.record(macro, status: .pending, text: text, detail: "Waiting for you — tap the notification to send",
                                 at: at, fireId: fireId)
                    updateBadge()
                }
                guard let entry = store.log.first(where: { $0.fireId == fireId }), entry.status == .pending else {
                    show("Already sent — \(macro.name)"); return
                }
                if tap.action == Scheduler.sendAction {
                    send(entry)
                } else {
                    editor = nil
                    outgoing = nil
                    waiting = entry
                }
            case .webhook: Task { await callWebhook(macro) }
            default: break
            }
        }
    }

    func openSystemSettings() {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
    }

    func remind(_ macro: Macro) async {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { show("Allow notifications in Settings to get reminders"); return }
        let content = UNMutableNotificationContent()
        content.title = macro.name
        content.body = expandTemplate(macro.messageBody, now: Date(), macroName: macro.name, locale: Locale(identifier: "en_GB"))
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false))
        try? await center.add(request)
        store.record(macro, status: .success, text: content.body, detail: "Reminder")
        show("Reminder on its way — \(macro.name)")
    }

    func callWebhook(_ macro: Macro) async {
        guard let s = macro.webhookUrl, let url = URL(string: s), url.scheme?.hasPrefix("http") == true else {
            show("Add a webhook URL first"); return
        }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = macro.webhookMethod
        let body = expandTemplate(macro.messageBody, now: Date(), macroName: macro.name, locale: Locale(identifier: "en_GB"))
        if macro.webhookMethod == "POST" { request.httpBody = Data(body.utf8) }
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            let ok = (200..<300).contains(code)
            store.record(macro, status: ok ? .success : .failed, text: "\(macro.webhookMethod) \(s)", detail: "HTTP \(code)")
            show(ok ? "Webhook called — \(macro.name)" : "Webhook answered \(code)")
        } catch {
            store.record(macro, status: .failed, text: "\(macro.webhookMethod) \(s)", detail: error.localizedDescription)
            show("Webhook failed — \(error.localizedDescription)")
        }
    }
}
