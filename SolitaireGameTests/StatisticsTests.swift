import XCTest
@testable import SolitaireGame

final class StatisticsTests: XCTestCase {
    private func makeRecord(
        isWin: Bool,
        score: Int = 0,
        elapsed: TimeInterval = 0,
        date: Date = Date()
    ) -> GameRecord {
        GameRecord(date: date, drawMode: 1, isWin: isWin, score: score, moves: 3, elapsedTime: elapsed)
    }

    func testEmptyRecordsReturnEmptySummary() {
        let summary = StatisticsSummary.from(records: [])

        XCTAssertEqual(summary.totalGames, 0)
        XCTAssertEqual(summary.wins, 0)
        XCTAssertEqual(summary.winRate, 0)
        XCTAssertNil(summary.bestTime)
        XCTAssertNil(summary.bestScore)
    }

    func testWinRateCalculation() {
        let records = [
            makeRecord(isWin: true),
            makeRecord(isWin: true),
            makeRecord(isWin: false)
        ]
        let summary = StatisticsSummary.from(records: records)

        XCTAssertEqual(summary.totalGames, 3)
        XCTAssertEqual(summary.wins, 2)
        XCTAssertEqual(summary.losses, 1)
        XCTAssertEqual(summary.winRate, 2.0 / 3.0, accuracy: 0.0001)
    }

    func testBestScoreAndTimeOnlyCountWins() {
        let records = [
            makeRecord(isWin: false, score: 999, elapsed: 5),
            makeRecord(isWin: true, score: 100, elapsed: 120),
            makeRecord(isWin: true, score: 200, elapsed: 60)
        ]
        let summary = StatisticsSummary.from(records: records)

        XCTAssertEqual(summary.bestScore, 200)
        XCTAssertEqual(summary.bestTime, 60)
    }

    func testStreakCalculation() {
        let records = [
            makeRecord(isWin: false),
            makeRecord(isWin: true),
            makeRecord(isWin: true),
            makeRecord(isWin: true)
        ]
        let summary = StatisticsSummary.from(records: records)

        XCTAssertEqual(summary.currentStreak, 3)
        XCTAssertEqual(summary.longestStreak, 3)
    }
}
