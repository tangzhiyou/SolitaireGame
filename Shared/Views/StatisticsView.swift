import SwiftUI
import SwiftData
import Charts

struct StatisticsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var statsVM = StatisticsViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                summaryCards
                winRateChart
                recentGamesList
            }
            .padding()
        }
        .navigationTitle("统计")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear { statsVM.refresh(context: modelContext) }
    }

    // MARK: - Summary Cards

    private var summaryCards: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 12) {
            summaryCard(title: "总场次", value: "\(statsVM.summary.totalGames)", icon: "gamecontroller.fill", color: .blue)
            summaryCard(title: "胜率", value: String(format: "%.0f%%", statsVM.summary.winRate * 100), icon: "percent", color: .green)
            summaryCard(title: "最佳用时", value: statsVM.summary.bestTime.map { statsVM.formatTime($0) } ?? "-", icon: "clock.fill", color: .orange)
            summaryCard(title: "最高得分", value: statsVM.summary.bestScore.map { "\($0)" } ?? "-", icon: "star.fill", color: .yellow)
            summaryCard(title: "当前连胜", value: "\(statsVM.summary.currentStreak)", icon: "flame.fill", color: .red)
            summaryCard(title: "最长连胜", value: "\(statsVM.summary.longestStreak)", icon: "trophy.fill", color: .purple)
        }
    }

    private func summaryCard(title: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.title3.weight(.bold))
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Win Rate Chart

    private var winRateChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("近期胜率趋势")
                .font(.headline)

            if statsVM.dailyWinRates.isEmpty {
                Text("暂无数据")
                    .foregroundStyle(.secondary)
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
            } else {
                Chart(statsVM.dailyWinRates) { item in
                    LineMark(
                        x: .value("日期", item.date, unit: .day),
                        y: .value("胜率", item.winRate * 100)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(.blue)

                    AreaMark(
                        x: .value("日期", item.date, unit: .day),
                        y: .value("胜率", item.winRate * 100)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(.blue.opacity(0.1))
                }
                .chartYScale(domain: 0...100)
                .chartYAxis {
                    AxisMarks(values: [0, 25, 50, 75, 100]) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let v = value.as(Int.self) {
                                Text("\(v)%")
                            }
                        }
                    }
                }
                .frame(height: 200)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Recent Games

    private var recentGamesList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("最近游戏")
                .font(.headline)

            if statsVM.recentRecords.isEmpty {
                Text("暂无记录")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(statsVM.recentRecords, id: \.persistentModelID) { record in
                    HStack {
                        Image(systemName: record.isWin ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(record.isWin ? .green : .red)

                        Text(statsVM.formatDate(record.date))
                            .font(.subheadline)

                        Spacer()

                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(record.score) 分")
                                .font(.subheadline.weight(.medium))
                            Text(statsVM.formatTime(record.elapsedTime))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                    if record.persistentModelID != statsVM.recentRecords.last?.persistentModelID {
                        Divider()
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}
