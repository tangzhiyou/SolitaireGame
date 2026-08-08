import Foundation
import SwiftData

@Model
final class GameRecord {
    var date: Date
    var drawMode: Int
    var isWin: Bool
    var score: Int
    var moves: Int
    var elapsedTime: TimeInterval

    init(date: Date, drawMode: Int, isWin: Bool, score: Int, moves: Int, elapsedTime: TimeInterval) {
        self.date = date
        self.drawMode = drawMode
        self.isWin = isWin
        self.score = score
        self.moves = moves
        self.elapsedTime = elapsedTime
    }
}

@Model
final class GameSettings {
    var drawMode: Int
    var enableUndo: Bool
    var enableAnimations: Bool
    var enableSound: Bool

    init(drawMode: Int = 1, enableUndo: Bool = true, enableAnimations: Bool = true, enableSound: Bool = true) {
        self.drawMode = drawMode
        self.enableUndo = enableUndo
        self.enableAnimations = enableAnimations
        self.enableSound = enableSound
    }

    var gameConfig: GameConfig {
        GameConfig(
            drawMode: DrawMode(rawValue: drawMode) ?? .drawOne,
            enableUndo: enableUndo,
            enableAnimations: enableAnimations,
            enableSound: enableSound
        )
    }
}

struct StatisticsSummary {
    var totalGames: Int
    var wins: Int
    var losses: Int
    var winRate: Double
    var averageTime: TimeInterval
    var bestTime: TimeInterval?
    var bestScore: Int?
    var currentStreak: Int
    var longestStreak: Int
    var averageMoves: Int

    static let empty = StatisticsSummary(
        totalGames: 0, wins: 0, losses: 0, winRate: 0,
        averageTime: 0, bestTime: nil, bestScore: nil,
        currentStreak: 0, longestStreak: 0, averageMoves: 0
    )

    static func from(records: [GameRecord]) -> StatisticsSummary {
        guard !records.isEmpty else { return .empty }

        let wins = records.filter(\.isWin)
        let losses = records.filter { !$0.isWin }
        let totalGames = records.count
        let winCount = wins.count

        let winRate = totalGames > 0 ? Double(winCount) / Double(totalGames) : 0

        let winTimes = wins.map(\.elapsedTime).filter { $0 > 0 }
        let averageTime = winTimes.isEmpty ? 0 : winTimes.reduce(0, +) / Double(winTimes.count)
        let bestTime = winTimes.min()
        let bestScore = wins.map(\.score).max()
        let averageMoves = wins.isEmpty ? 0 : wins.map(\.moves).reduce(0, +) / wins.count

        var currentStreak = 0
        var longestStreak = 0
        var tempStreak = 0

        let sorted = records.sorted { $0.date < $1.date }
        for record in sorted {
            if record.isWin {
                tempStreak += 1
                longestStreak = max(longestStreak, tempStreak)
            } else {
                tempStreak = 0
            }
        }

        for record in sorted.reversed() {
            if record.isWin {
                currentStreak += 1
            } else {
                break
            }
        }

        return StatisticsSummary(
            totalGames: totalGames,
            wins: winCount,
            losses: losses.count,
            winRate: winRate,
            averageTime: averageTime,
            bestTime: bestTime,
            bestScore: bestScore,
            currentStreak: currentStreak,
            longestStreak: longestStreak,
            averageMoves: averageMoves
        )
    }
}
