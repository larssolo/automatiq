import MessageUI
import SwiftUI
import TextFoxCore
import UIKit

/// The send sheet: for an AI text that's set to "Ask me first", the review comes first (edit it,
/// get a new suggestion, copy or report it); Send then opens Messages with the checked text.
struct SendSheet: View {
    @Environment(AppState.self) private var app
    @State private var message: OutgoingMessage
    @State private var reviewing: Bool

    init(message: OutgoingMessage) {
        _message = State(initialValue: message)
        _reviewing = State(initialValue: message.review)
    }

    var body: some View {
        if reviewing {
            AIReviewView(message: $message, onSend: { reviewing = false }, onDiscard: {
                app.outgoing = nil
                app.show("Not sent — it waits in Ready to send")
            })
        } else {
            MessageComposer(message: message) { result in app.finishedSending(message, result) }
                .ignoresSafeArea()
        }
    }
}

/// "Send AI message?": the text is editable, with Copy text, New suggestion and Report, as on Android.
struct AIReviewView: View {
    @Binding var message: OutgoingMessage
    let onSend: () -> Void
    let onDiscard: () -> Void
    @State private var busy = false
    @State private var error: String?
    @State private var reporting = false
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("To " + message.recipients.map(maskPhone).joined(separator: ", "))
                        .font(.sans(14)).foregroundStyle(Brand.mute)
                    FieldBox(label: "Message (editable)") {
                        TextField("", text: $message.body, axis: .vertical)
                            .lineLimit(3...10)
                            .textInputAutocapitalization(.sentences)
                            .accessibilityIdentifier("reviewText")
                    }
                    HStack(spacing: 18) {
                        Button {
                            UIPasteboard.general.string = message.body
                            copied = true
                        } label: { Label(copied ? "Copied" : "Copy text", systemImage: "doc.on.doc") }
                        Button {
                            busy = true; error = nil
                            Task {
                                let (text, note) = await AI.text(for: message.macro)
                                if note?.hasPrefix("AI ·") == true {
                                    message.body = text; message.aiText = text; message.note = note
                                } else {
                                    error = note ?? "No new suggestion"
                                }
                                busy = false
                            }
                        } label: { Label(busy ? "Writing…" : "New suggestion", systemImage: "arrow.clockwise") }
                        .disabled(busy)
                        Button { reporting = true } label: { Label("Report", systemImage: "flag") }
                    }
                    .font(.sans(14, medium: true)).foregroundStyle(Brand.green)
                    .buttonStyle(.borderless)
                    if let error { Label(error, systemImage: "exclamationmark.triangle.fill").font(.sans(13)).foregroundStyle(Brand.amber) }
                    HStack(spacing: 12) {
                        Spacer()
                        Button("Discard", action: onDiscard)
                            .font(.sans(16, medium: true)).foregroundStyle(Brand.green)
                        Button(action: onSend) {
                            Text("Send").font(.sans(16, medium: true)).foregroundStyle(.black)
                                .padding(.horizontal, 28).frame(minHeight: 48).background(Capsule().fill(Brand.green))
                        }
                        .disabled(message.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || busy)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
                .padding(18)
            }
            .background(Brand.sheet)
            .navigationTitle("Send AI message?").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $reporting) {
                AIReportView(aiText: message.aiText ?? message.body, model: message.note)
            }
        }
    }
}

/// Report an offensive or wrong AI text. Only the AI text, the reason and the note leave the phone.
struct AIReportView: View {
    let aiText: String
    let model: String?
    @Environment(\.dismiss) private var dismiss
    @State private var reason: AIReport.Reason?
    @State private var note = ""
    @State private var sending = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section { Text("“\(aiText)”").font(.sans(14)).lineLimit(4) }
                Section("What's wrong with it?") {
                    ForEach(AIReport.Reason.allCases) { r in
                        Button { reason = r } label: {
                            HStack {
                                Text(r.label).foregroundStyle(Brand.onSurface)
                                Spacer()
                                if reason == r { Image(systemName: "checkmark").foregroundStyle(Brand.green) }
                            }
                        }
                    }
                }
                Section("Details (optional)") {
                    TextField("", text: $note, axis: .vertical).lineLimit(2...5)
                }
                if let error { Text(error).foregroundStyle(Brand.amber) }
            }
            .navigationTitle("Report AI text").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(sending) }
                ToolbarItem(placement: .confirmationAction) {
                    Button(sending ? "Sending…" : "Send") {
                        guard let reason else { return }
                        sending = true; error = nil
                        Task {
                            do {
                                try await AIReport.send(reason: reason, aiText: aiText, note: note, model: model)
                                dismiss()
                            } catch let e {
                                error = "Couldn't send the report: \(e.localizedDescription)"
                                sending = false
                            }
                        }
                    }
                    .disabled(reason == nil || sending)
                }
            }
        }
    }
}

/// The same report store as the Android app (an anonymous Neon token, then one row in ai_reports).
enum AIReport {
    enum Reason: String, CaseIterable, Identifiable {
        case offensive, harmful, inaccurate, spam, other
        var id: String { rawValue }
        var label: String {
            switch self {
            case .offensive: "Offensive or hateful"
            case .harmful: "Harmful or dangerous"
            case .inaccurate: "Wrong or misleading"
            case .spam: "Spam"
            case .other: "Something else"
            }
        }
    }

    private static let auth = "https://ep-withered-boat-b99idpnw.neonauth.c-7.eu-central-1.aws.neon.tech/neondb/auth"
    private static let api = "https://ep-withered-boat-b99idpnw.apirest.c-7.eu-central-1.aws.neon.tech/neondb/rest/v1"

    static func send(reason: Reason, aiText: String, note: String, model: String?) async throws {
        var tokenRequest = URLRequest(url: URL(string: "\(auth)/token/anonymous")!, timeoutInterval: 10)
        tokenRequest.httpMethod = "GET"
        let (tokenData, tokenResponse) = try await URLSession.shared.data(for: tokenRequest)
        try check(tokenResponse)
        struct Token: Decodable { let token: String }
        let token = try JSONDecoder().decode(Token.self, from: tokenData).token

        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        var body: [String: Any] = [
            "reason": reason.rawValue,
            "source": "variation",
            "ai_text": String(aiText.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2000)).nonEmpty ?? "(empty)",
            "app_version": "ios-" + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"),
        ]
        if !trimmedNote.isEmpty { body["note"] = String(trimmedNote.prefix(1000)) }
        if let model { body["model"] = String(model.replacingOccurrences(of: "AI · ", with: "").prefix(64)) }

        var r = URLRequest(url: URL(string: "\(api)/ai_reports")!, timeoutInterval: 15)
        r.httpMethod = "POST"
        r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (_, response) = try await URLSession.shared.data(for: r)
        try check(response)
    }

    private static func check(_ response: URLResponse) throws {
        guard let code = (response as? HTTPURLResponse)?.statusCode, (200..<300).contains(code) else {
            throw URLError(.badServerResponse)
        }
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
