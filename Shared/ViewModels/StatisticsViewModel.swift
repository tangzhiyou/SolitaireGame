import Foundation
import SwiftData

@Observable
final class StatisticsViewModel {
    var summary: StatisticsSummary = .empty
    var recentRecords: [GameRecord] = []
    var dailyWinRates: [DailyWinRate] = []

    struct DailyWinRate: Identifiable {
        let id = UUID()
        let date: Date
        let winRate: Double
        let totalGames: Int
    }

    func refresh(context: ModelContext) {
        let descriptor = FetchDescriptor<GameRecord>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        guard let records = try? context.fetch(descriptor) else { return }

        summary = StatisticsSummary.from(records: records)
        recentRecords = Array(records.prefix(20))
        computeDailyStats(from: records)
    }

    private func computeDailyStats(from records: [GameRecord]) {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: records) { record in
            calendar.startOfDay(for: record.date)
        }

        dailyWinRates = grouped.map { date, dayRecords in
            let wins = dayRecords.filter(\.isWin).count
            let total = dayRecords.count
            let rate = total > 0 ? Double(wins) / Double(total) : 0
            return DailyWinRate(date: date, winRate: rate, totalGames: total)
        }.sorted { $0.date < $1.date }
         .suffix(30)
         .map { $0 }
    }

    func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
