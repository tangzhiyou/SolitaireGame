import SwiftUI
import SwiftData

@main
struct SolitaireGameApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [GameRecord.self, GameSettings.self])
        #if os(macOS)
        .defaultSize(width: 800, height: 650)
        .windowResizability(.contentMinSize)
        #endif
    }
}
