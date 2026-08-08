import SwiftUI
import SwiftData

@main
struct SolitaireGameApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                #if os(macOS)
                .frame(minWidth: 900, minHeight: 650)
                #endif
        }
        .modelContainer(for: [GameRecord.self, GameSettings.self])
        #if os(macOS)
        .defaultSize(width: 1024, height: 768)
        .windowResizability(.contentMinSize)
        #endif
    }
}
