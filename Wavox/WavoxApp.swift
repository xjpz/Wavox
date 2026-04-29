import SwiftUI

@main
struct WavoxApp: App {
    @StateObject private var engine = VoiceChangerEngine()

    var body: some Scene {
        WindowGroup {
            MainVoiceChangerView()
                .environmentObject(engine)
        }
    }
}
