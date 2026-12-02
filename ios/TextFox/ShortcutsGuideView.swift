import SwiftUI
import TextFoxCore

/// How to make TextFox send on its own: iPhone apps can't send texts in the background, but a
/// Shortcuts automation can, using TextFox's actions for the text and the recipients.
struct ShortcutsGuideView: View {
    @Environment(\.dismiss) private var dismiss
    var focus: TriggerType = .scheduled

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Each kind of trigger has its own ready-made shortcut. Get it once, switch it on, and it covers every macro of that kind.")
                        .font(.sans(15)).foregroundStyle(Brand.onSurface)
                    FilmButton(film: .otherTriggers)

                    if supportsNotificationAutomation {
                        guide(title: "Scheduled and place macros", icon: "clock", steps: [
                            "In TextFox → **Settings** → **Send automatically**, add the **TextFox Send** shortcut and turn on its automation.",
                            "That's all: it starts by itself with every TextFox notification and sends what's due.",
                        ], highlight: focus == .scheduled || focus == .location)
                    } else {
                        guide(title: "Scheduled macro", icon: "clock", steps: [
                            "In TextFox → **Settings** → **Send automatically**, get the **TextFox Send** shortcut (once).",
                            "In **Shortcuts** → **Automation** → **+** → **Time of Day**, set the macro's time and **Daily**. Choose **Run Immediately**.",
                            "Pick **TextFox Send** under **My Shortcuts**. It sends every TextFox text due at that time — one automation covers them all.",
                        ], highlight: focus == .scheduled)
                    }

                    shared(title: "Auto-reply", icon: "arrowshape.turn.up.left.fill", url: autoReplyShortcutURL, steps: [
                        "Tap **Get** and **Add Shortcut**.",
                        "Under **Automation**, tap **Message** (Finish Setting Up) and choose the **Sender** — or switch it to **Message contains** a word. iPhone needs one of them. Then turn the switch on.",
                        "Tap the shortcut once in Shortcuts and tap **Allow** when asked, so it can run by itself.",
                        "It answers with your auto-reply macros, AI replies and quiet hours included.",
                    ], fallback: [
                        "Open **Shortcuts** → **Automation** → **+** → **Message**, set **Sender** or **Message Contains**.",
                        "Add **Get TextFox Auto-Reply** with **Sender** and **Message** from **Shortcut Input**.",
                        "Add **If** **TextFox Auto-Reply** **has any value** → **Send Message** to the **Sender**.",
                    ], highlight: focus == .incoming)

                    shared(title: "Charging", icon: "battery.100percent.bolt", url: chargerShortcutURL, steps: [
                        "Tap **Get** and **Add Shortcut**, then turn its switch on under **Automation**.",
                        "Tap the shortcut once in Shortcuts and tap **Allow** (or **Always Allow**). iPhone asks only the first time — until then it can't run by itself.",
                        "Make macros with **When: Charging** — plugged in or unplugged. One shortcut covers them all.",
                    ], fallback: nil, highlight: focus == .charging)

                    shared(title: "Wi-Fi", icon: "wifi", url: wifiShortcutURL, steps: [
                        "Tap **Get** and **Add Shortcut**, then turn its switch on under **Automation**.",
                        "Tap the shortcut once in Shortcuts and tap **Allow** (or **Always Allow**). iPhone asks only the first time — until then it can't run by itself.",
                        "Make macros with **When: Wi-Fi** and the network's name, or leave it blank for any. It runs on every network you join or leave.",
                    ], fallback: nil, highlight: focus == .wifi)

                    shared(title: "Bluetooth", icon: "antenna.radiowaves.left.and.right", url: bluetoothShortcutURL, steps: [
                        "Tap **Get** and **Add Shortcut**, then turn its switch on under **Automation**.",
                        "Tap the shortcut once in Shortcuts and tap **Allow** (or **Always Allow**). iPhone asks only the first time — until then it can't run by itself.",
                        "Make macros with **When: Bluetooth** and the device's name as it shows in Settings → Bluetooth. TextFox sees audio devices — car kits, headphones and speakers.",
                    ], fallback: nil, highlight: focus == .bluetooth)

                    Text("TextFox logs every message it hands to Shortcuts, so the Log shows what went out.")
                        .font(.sans(13)).foregroundStyle(Brand.mute)
                    Button {
                        if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
                    } label: {
                        Text("Open Shortcuts").font(.sans(16, medium: true)).foregroundStyle(.black)
                            .frame(maxWidth: .infinity, minHeight: 50).background(Capsule().fill(Brand.green))
                    }
                }
                .padding(18)
            }
            .background(Brand.sheet)
            .navigationTitle("Send automatically")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    /// A shared shortcut: Get adds it (automation included); the steps say what's left to switch on.
    /// Until the link exists, the hand-made steps (or the plain steps) are shown instead.
    @ViewBuilder
    private func shared(title: String, icon: String, url: URL?, steps: [String], fallback: [String]?, highlight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            guide(title: title, icon: icon, steps: url == nil ? (fallback ?? steps) : steps, highlight: highlight)
            if let url {
                Button { UIApplication.shared.open(url) } label: {
                    Label("Get TextFox \(title == "Auto-reply" ? "Auto-Reply" : title == "Charging" ? "Charger" : title)", systemImage: "plus.circle.fill")
                        .font(.sans(15, medium: true)).foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 44).background(Capsule().fill(Brand.green))
                }
                .accessibilityIdentifier("get-\(title)")
            }
        }
    }

    private func guide(title: String, icon: String, steps: [String], highlight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon).font(.mono(14, medium: true)).foregroundStyle(highlight ? Brand.green : Brand.onSurface)
            ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)").font(.mono(13, medium: true)).foregroundStyle(.black)
                        .frame(width: 22, height: 22).background(Circle().fill(highlight ? Brand.green : Brand.mute))
                    Text(LocalizedStringKey(step)).font(.sans(15)).foregroundStyle(Brand.onSurface)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LeafShape().fill(Color(hex: 0x232325)))
        .overlay(LeafShape().stroke(highlight ? Brand.green.opacity(0.4) : Color.white.opacity(0.06)))
    }
}
