import SwiftUI

struct ContentView: View {
    @State private var gameEngine = GameEngine()
    @State private var gameViewModel: GameViewModel

    init() {
        let engine = GameEngine()
        _gameEngine = State(initialValue: engine)
        _gameViewModel = State(initialValue: GameViewModel(engine: engine))
    }

    var body: some View {
        #if os(macOS)
        macOSLayout
        #else
        iOSLayout
        #endif
    }

    // MARK: - macOS: Navigation Split View

    #if os(macOS)
    private var macOSLayout: some View {
        NavigationSplitView {
            List {
                NavigationLink(destination: GameBoardView(viewModel: gameViewModel)) {
                    Label("游戏", systemImage: "play.rectangle.fill")
                }
                NavigationLink(destination: StatisticsView()) {
                    Label("统计", systemImage: "chart.bar.fill")
                }
                NavigationLink(destination: SettingsView()) {
                    Label("设置", systemImage: "gear")
                }
            }
            .navigationTitle("纸牌")
            .listStyle(.sidebar)
            .frame(minWidth: 180)
        } detail: {
            GameBoardView(viewModel: gameViewModel)
        }
    }
    #endif

    // MARK: - iOS: Tab View

    #if os(iOS)
    private var iOSLayout: some View {
        TabView {
            NavigationStack {
                GameBoardView(viewModel: gameViewModel)
            }
            .tabItem {
                Label("游戏", systemImage: "play.rectangle.fill")
            }

            NavigationStack {
                StatisticsView()
            }
            .tabItem {
                Label("统计", systemImage: "chart.bar.fill")
            }

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("设置", systemImage: "gear")
            }
        }
    }
    #endif
}
