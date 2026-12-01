import Foundation

// Charging, Wi-Fi and Bluetooth macros on iPhone. A shared shortcut ("TextFox Charger", "TextFox
// Wi-Fi", "TextFox Bluetooth") starts on the change and asks TextFox which macros to run. TextFox
// compares what's connected now with what was connected the last time it looked: what appeared is
// a connect, what went away a disconnect.

public extension TriggerType {
    /// Started by plugging in, a Wi-Fi network or a Bluetooth device.
    var isStateTrigger: Bool { [.charging, .wifi, .bluetooth].contains(self) }
}

public extension Macro {
    /// The network or device the macro waits for, as the user named it; nil = any.
    var stateTargetName: String? {
        let label = triggerTargetLabel?.trimmingCharacters(in: .whitespaces) ?? ""
        if !label.isEmpty { return label }
        let target = triggerTarget?.trimmingCharacters(in: .whitespaces) ?? ""
        return target.isEmpty ? nil : target
    }
}

/// What a state shortcut's run changed. `wasKnown` is false the first time (nothing to compare with).
public struct StateChange: Equatable, Sendable {
    public var connected: Set<String>
    public var disconnected: Set<String>
    public var wasKnown: Bool

    public init(was: Set<String>?, now: Set<String>) {
        connected = now.subtracting(was ?? [])
        disconnected = (was ?? []).subtracting(now)
        wasKnown = was != nil
    }
}

/// The macros of [trigger] that a change fires. The first run (nothing remembered yet) counts what's
/// connected now as just connected and, with nothing connected, as a disconnect from anything.
public func macrosFiring(_ macros: [Macro], trigger: TriggerType, change: StateChange) -> [Macro] {
    func has(_ set: Set<String>, _ name: String) -> Bool { set.contains { $0.caseInsensitiveCompare(name) == .orderedSame } }
    return macros.filter { m in
        guard m.enabled, m.triggerType == trigger else { return false }
        let target = trigger == .charging ? nil : m.stateTargetName
        if m.triggerOnConnect {
            return target.map { has(change.connected, $0) } ?? !change.connected.isEmpty
        }
        if !change.wasKnown && change.connected.isEmpty && change.disconnected.isEmpty { return true }
        return target.map { has(change.disconnected, $0) } ?? !change.disconnected.isEmpty
    }
}
