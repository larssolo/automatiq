import AVKit
import SwiftUI

/// The short how-to films bundled with the app (TextFox/Films, made by docs/ios/films/make-films.sh).
enum Film: String, Identifiable {
    case sendAutomatically = "send-automatically"
    case otherTriggers = "other-triggers"

    var id: String { rawValue }
    var title: String {
        switch self {
        case .sendAutomatically: "Send automatically"
        case .otherTriggers: "Auto-replies and other triggers"
        }
    }
    var url: URL? { Bundle.main.url(forResource: rawValue, withExtension: "mp4") }
}

/// A "Watch how" link that plays a film in a sheet.
struct FilmButton: View {
    let film: Film
    @State private var playing: Film?

    var body: some View {
        if film.url != nil {
            Button { playing = film } label: {
                Label("Watch how (1 min)", systemImage: "play.circle.fill").font(.sans(14, medium: true))
            }
            .foregroundStyle(Brand.green)
            .accessibilityIdentifier("film-\(film.rawValue)")
            .sheet(item: $playing) { FilmPlayer(film: $0) }
        }
    }
}

struct FilmPlayer: View {
    let film: Film
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?

    var body: some View {
        NavigationStack {
            VideoPlayer(player: player)
                .ignoresSafeArea(edges: .bottom)
                .background(Color.black)
                .navigationTitle(film.title).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .onAppear {
            guard let url = film.url else { return }
            // Plays even with the ring/silent switch off; the films have no sound anyway.
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
            player = AVPlayer(url: url)
            player?.play()
        }
        .onDisappear { player?.pause() }
    }
}
