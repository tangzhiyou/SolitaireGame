import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var drawMode: DrawMode = .drawOne
    @State private var enableUndo: Bool = true
    @State private var enableAnimations: Bool = true
    @State private var enableSound: Bool = true
    @State private var showResetConfirm = false
    @State private var hasLoaded = false

    var body: some View {
        Form {
            Section("游戏设置") {
                Picker("翻牌模式", selection: $drawMode) {
                    ForEach(DrawMode.allCases, id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }

                Toggle("启用撤销", isOn: $enableUndo)
                Toggle("动画效果", isOn: $enableAnimations)
                Toggle("音效", isOn: $enableSound)
            }

            Section("说明") {
                LabeledContent("翻1张", value: "每次从牌堆翻出1张牌，难度较低")
                LabeledContent("翻3张", value: "每次从牌堆翻出3张牌，只能操作最上方的牌，难度较高")
            }

            Section {
                Button("清除所有记录", role: .destructive) {
                    showResetConfirm = true
                }
            }
        }
        .navigationTitle("设置")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear { loadSettings() }
        .onChange(of: drawMode) { _, _ in saveSettings() }
        .onChange(of: enableUndo) { _, _ in saveSettings() }
        .onChange(of: enableAnimations) { _, _ in saveSettings() }
        .onChange(of: enableSound) { _, _ in saveSettings() }
        .alert("确认清除", isPresented: $showResetConfirm) {
            Button("取消", role: .cancel) {}
            Button("清除", role: .destructive) { clearRecords() }
        } message: {
            Text("将删除所有游戏记录和统计数据，此操作不可撤销。")
        }
    }

    private func loadSettings() {
        guard !hasLoaded else { return }
        hasLoaded = true
        let descriptor = FetchDescriptor<GameSettings>()
        if let existing = try? modelContext.fetch(descriptor).first {
            drawMode = DrawMode(rawValue: existing.drawMode) ?? .drawOne
            enableUndo = existing.enableUndo
            enableAnimations = existing.enableAnimations
            enableSound = existing.enableSound
        }
    }

    private func saveSettings() {
        let descriptor = FetchDescriptor<GameSettings>()
        if let existing = try? modelContext.fetch(descriptor).first {
            existing.drawMode = drawMode.rawValue
            existing.enableUndo = enableUndo
            existing.enableAnimations = enableAnimations
            existing.enableSound = enableSound
        } else {
            let new = GameSettings(
                drawMode: drawMode.rawValue,
                enableUndo: enableUndo,
                enableAnimations: enableAnimations,
                enableSound: enableSound
            )
            modelContext.insert(new)
        }
        try? modelContext.save()
    }

    private func clearRecords() {
        try? modelContext.delete(model: GameRecord.self)
        try? modelContext.save()
    }
}
