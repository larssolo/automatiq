import Foundation

// Sending by itself on iPhone goes through five shared shortcuts, one per kind of trigger. Apps
// can't read Shortcuts' switches, so TextFox only knows what the shortcuts' own runs tell it:
// - any run means the shortcut is there and may run TextFox's actions ("allowed");
// - a run its automation started by itself (a real change, a real message, a TextFox
//   notification) means its switch is on ("working").
// The setup screen starts one run itself, to get iPhone's one-time Allow question out of the way,
// and can open a short live test. Both kinds of run give Shortcuts nothing back, so no text goes out.

/// The shared shortcuts, one per kind of trigger.
public enum AutoKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case send, autoReply, charger, wifi, bluetooth

    public var id: String { rawValue }

    /// The shortcut's name as it arrives in Shortcuts (the shared iCloud links decide it).
    public var shortcutName: String {
        switch self {
        case .send: "TextFox Send"
        case .autoReply: "TextFox Auto-Reply"
        case .charger: "TextFox Charger"
        case .wifi: "TextFox Wi-Fi"
        case .bluetooth: "TextFox Bluetooth"
        }
    }

    /// The shortcut that runs macros of [trigger]; nil for those that need none (manual) or can't run.
    /// Place macros go through TextFox Send only where iOS can start it from their notification.
    public init?(trigger: TriggerType, notificationAutomation: Bool = true) {
        switch trigger {
        case .scheduled: self = .send
        case .location: if notificationAutomation { self = .send } else { return nil }
        case .incoming: self = .autoReply
        case .charging: self = .charger
        case .wifi: self = .wifi
        case .bluetooth: self = .bluetooth
        case .manual, .missedCall: return nil
        }
    }

    /// Whether [macro] goes out through this shortcut (and so needs it to be working).
    public func needed(by macro: Macro, notificationAutomation: Bool = true) -> Bool {
        guard macro.enabled, AutoKind(trigger: macro.triggerType, notificationAutomation: notificationAutomation) == self else { return false }
        switch self {
        case .send: return macro.actionType == .sms && !macro.recipients.isEmpty
        case .autoReply: return macro.actionType == .sms
        case .charger, .wifi, .bluetooth: return true
        }
    }
}

/// What one shortcut's runs have shown, in seconds since 1970.
public struct AutoRecord: Codable, Hashable, Sendable {
    /// The last run of any kind: the shortcut exists and may run TextFox's actions.
    public var ranAt: Double?
    /// The last run its automation started by itself.
    public var workingAt: Double?
    /// The setup screen asked Shortcuts to run it: the next run (within `autoPingLifetime`) is that one.
    public var pingAt: Double?
    /// A live test is open from `testFrom` until `testUntil`: runs in it send nothing.
    public var testFrom: Double?
    public var testUntil: Double?

    public init() {}
}

/// What a run of a shared shortcut is, and so what TextFox's action gives back.
public enum AutoRunMode: Equatable, Sendable {
    /// The setup screen's own run (only there for iPhone's Allow question).
    case setup
    /// A run during a live test.
    case test
    /// Everything else: do the real work.
    case real

    /// Setup and test runs give Shortcuts nothing, so nothing is sent.
    public var sends: Bool { self == .real }
}

public enum AutoStatus: Equatable, Sendable {
    /// No run seen yet.
    case notSetUp
    /// It has run, but never by itself yet: the automation still has to be switched on (or proved).
    case allowed
    /// Its automation has started it by itself; `last` is the latest such run.
    case working(last: Date)

    public var isWorking: Bool { if case .working = self { true } else { false } }
}

/// How long a setup run may take to arrive (the Allow question waits for the user).
public let autoPingLifetime: Double = 180
/// How long a live test waits for the automation.
public let autoTestLength: Double = 120
/// After a test passes, runs still send nothing this long ("turn Wi-Fi off and on" is two runs).
public let autoTestGrace: Double = 45

public struct AutoSetup: Codable, Hashable, Sendable {
    public var records: [String: AutoRecord] = [:]

    public init() {}

    public subscript(kind: AutoKind) -> AutoRecord {
        get { records[kind.rawValue] ?? AutoRecord() }
        set { records[kind.rawValue] = newValue }
    }

    /// The setup screen is about to run the shortcut itself.
    public mutating func startPing(_ kind: AutoKind, at now: Double) { self[kind].pingAt = now }

    /// The setup run came back without reaching TextFox (not found, cancelled): forget it.
    public mutating func cancelPing(_ kind: AutoKind) { self[kind].pingAt = nil }

    /// Whether a setup run is still on its way.
    public func pinging(_ kind: AutoKind, at now: Double) -> Bool {
        guard let p = self[kind].pingAt else { return false }
        return now - p < autoPingLifetime
    }

    public mutating func startTest(_ kind: AutoKind, at now: Double) {
        self[kind].testFrom = now
        self[kind].testUntil = now + autoTestLength
    }

    /// The test screen closed: an unfinished test ends now; a passed one keeps its short grace.
    public mutating func endTest(_ kind: AutoKind, at now: Double) {
        guard let until = self[kind].testUntil, until > now else { return }
        if !testPassed(kind) { self[kind].testUntil = now }
    }

    public func testing(_ kind: AutoKind, at now: Double) -> Bool {
        let r = self[kind]
        guard let from = r.testFrom, let until = r.testUntil else { return false }
        return now >= from && now < until
    }

    /// The automation started the shortcut by itself since the last test began.
    public func testPassed(_ kind: AutoKind) -> Bool {
        let r = self[kind]
        guard let from = r.testFrom, let w = r.workingAt else { return false }
        return w >= from
    }

    /// A run of [kind]'s shortcut at [now]. [automatic] says whether this run shows that the
    /// automation started it by itself. Returns what the action should do; only `.real` sends.
    public mutating func run(_ kind: AutoKind, at now: Double, automatic: Bool) -> AutoRunMode {
        var r = self[kind]
        defer { self[kind] = r }
        r.ranAt = now
        if let p = r.pingAt {
            r.pingAt = nil
            if now - p >= 0 && now - p < autoPingLifetime { return .setup }
        }
        if let from = r.testFrom, let until = r.testUntil, now >= from, now < until {
            if automatic {
                if r.workingAt.map({ $0 < from }) ?? true { r.testUntil = min(until, now + autoTestGrace) }
                r.workingAt = now
            }
            return .test
        }
        if automatic { r.workingAt = now }
        return .real
    }

    /// The automation plainly didn't run when it should have (it was switched off or removed).
    public mutating func lost(_ kind: AutoKind) { self[kind].workingAt = nil }

    public func status(_ kind: AutoKind) -> AutoStatus {
        let r = self[kind]
        if let w = r.workingAt { return .working(last: Date(timeIntervalSince1970: w)) }
        return r.ranAt == nil ? .notSetUp : .allowed
    }

    /// Settings saved before this existed: what the older fields already proved.
    public static func legacy(sendWorkingAt: Double?, sendRanAt: Double?, stateRunAt: [String: Double]) -> AutoSetup {
        var s = AutoSetup()
        if let w = sendWorkingAt { s[.send].workingAt = w; s[.send].ranAt = max(w, sendRanAt ?? w) }
        else if let r = sendRanAt { s[.send].ranAt = r }
        // The state shortcuts only noted that they ran, not whether they started by themselves.
        for (key, kind) in [("charger", AutoKind.charger), ("wifi", .wifi), ("bluetooth", .bluetooth)] {
            if let r = stateRunAt[key] { s[kind].ranAt = r }
        }
        return s
    }
}

/// "today 09:00", "yesterday 21:14", "Wed 08:00" within a week, else "3 Dec".
public func formatLastRun(_ at: Date, now: Date = Date(), timeZone: TimeZone = .current) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_GB")
    f.timeZone = timeZone
    f.dateFormat = "HH:mm"
    let time = f.string(from: at)
    switch CivilDate(now, in: timeZone).epochDay - CivilDate(at, in: timeZone).epochDay {
    case ...0: return "today \(time)"
    case 1: return "yesterday \(time)"
    case 2..<7: f.dateFormat = "EEE"; return "\(f.string(from: at)) \(time)"
    default: f.dateFormat = "d MMM"; return f.string(from: at)
    }
}
