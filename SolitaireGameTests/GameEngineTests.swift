import XCTest
@testable import SolitaireGame

final class GameEngineTests: XCTestCase {
    private var engine: GameEngine!

    override func setUpWithError() throws {
        engine = GameEngine(config: .default)
        engine.newGame()
    }

    // MARK: - 发牌

    func testNewGameDealsFullDeck() {
        let total = engine.stock.count
            + engine.waste.count
            + engine.foundations.reduce(0) { $0 + $1.count }
            + engine.tableau.reduce(0) { $0 + $1.count }
        XCTAssertEqual(total, 52)
        XCTAssertEqual(engine.score, 0)
        XCTAssertEqual(engine.moves, 0)
        XCTAssertFalse(engine.isGameWon)
    }

    func testNewGameTableauLayout() {
        XCTAssertEqual(engine.tableau.count, 7)
        for (index, pile) in engine.tableau.enumerated() {
            XCTAssertEqual(pile.count, index + 1, "第 \(index) 列应有 \(index + 1) 张牌")
            XCTAssertEqual(pile.last?.isFaceUp, true, "第 \(index) 列顶牌应翻面")
            XCTAssertTrue(pile.dropLast().allSatisfy { !$0.isFaceUp }, "第 \(index) 列除顶牌外应背面朝上")
        }
    }

    // MARK: - 翻牌

    func testDrawFromStockInDrawOneMode() {
        let stockBefore = engine.stock.count
        engine.drawFromStock()

        XCTAssertEqual(engine.stock.count, stockBefore - 1)
        XCTAssertEqual(engine.waste.count, 1)
        XCTAssertEqual(engine.waste.last?.isFaceUp, true)
        XCTAssertEqual(engine.moves, 1)
    }

    func testDrawThreeModeDrawsThreeCards() {
        engine.updateConfig(GameConfig(
            drawMode: .drawThree,
            enableUndo: true,
            enableAnimations: true,
            enableSound: true
        ))
        engine.newGame()

        let stockBefore = engine.stock.count
        engine.drawFromStock()

        XCTAssertEqual(engine.stock.count, stockBefore - 3)
        XCTAssertEqual(engine.waste.count, 3)
    }

    func testWasteRecyclesWhenStockIsEmpty() {
        let initialStock = engine.stock.count
        for _ in 0..<initialStock {
            engine.drawFromStock()
        }
        XCTAssertTrue(engine.stock.isEmpty)
        XCTAssertEqual(engine.waste.count, initialStock)

        engine.drawFromStock()

        XCTAssertEqual(engine.stock.count, initialStock)
        XCTAssertTrue(engine.waste.isEmpty)
        XCTAssertTrue(engine.stock.allSatisfy { !$0.isFaceUp }, "回收后的牌堆应背面朝上")
    }

    // MARK: - 叠牌规则

    func testCanPlaceKingOnEmptyColumn() {
        XCTAssertTrue(engine.canPlaceOnTableau(Card(suit: .spades, rank: .king), column: 0))
    }

    func testCannotPlaceNonKingOnEmptyColumn() {
        XCTAssertFalse(engine.canPlaceOnTableau(Card(suit: .spades, rank: .queen), column: 0))
    }

    func testAlternatingColorsAndDescendingRank() {
        let column = 0
        engine.tableau[column] = [Card(suit: .spades, rank: .king, isFaceUp: true)]

        XCTAssertTrue(engine.canPlaceOnTableau(Card(suit: .hearts, rank: .queen), column: column))
        XCTAssertFalse(engine.canPlaceOnTableau(Card(suit: .clubs, rank: .queen), column: column), "同色不能叠放")
        XCTAssertFalse(engine.canPlaceOnTableau(Card(suit: .hearts, rank: .king), column: column), "点数不连续不能叠放")
    }

    func testCannotPlaceOnFaceDownCard() {
        let column = 0
        engine.tableau[column] = [Card(suit: .spades, rank: .king, isFaceUp: false)]
        XCTAssertFalse(engine.canPlaceOnTableau(Card(suit: .hearts, rank: .queen), column: column))
    }

    // MARK: - 移动

    func testMoveWasteToTableauUpdatesStateAndScore() {
        engine.waste = [Card(suit: .hearts, rank: .queen, isFaceUp: true)]
        engine.tableau[0] = [Card(suit: .spades, rank: .king, isFaceUp: true)]

        XCTAssertTrue(engine.moveWasteToTableau(column: 0))
        XCTAssertTrue(engine.waste.isEmpty)
        XCTAssertEqual(engine.tableau[0].last?.rank, .queen)
        XCTAssertEqual(engine.score, GameMove.wasteToTableau(column: 0).scoreDelta)
        XCTAssertEqual(engine.moves, 1)
    }

    func testInvalidWasteMoveDoesNotMutateState() {
        engine.waste = [Card(suit: .hearts, rank: .queen, isFaceUp: true)]
        engine.tableau[0] = [Card(suit: .hearts, rank: .jack, isFaceUp: true)]

        XCTAssertFalse(engine.moveWasteToTableau(column: 0))
        XCTAssertEqual(engine.waste.count, 1)
        XCTAssertEqual(engine.tableau[0].count, 1)
        XCTAssertEqual(engine.score, 0)
        XCTAssertEqual(engine.moves, 0)
    }

    func testMoveAceToFoundation() {
        engine.waste = [Card(suit: .spades, rank: .ace, isFaceUp: true)]

        XCTAssertTrue(engine.moveWasteToFoundation())
        XCTAssertEqual(engine.foundations[0].last?.suit, .spades)
        XCTAssertEqual(engine.foundations[0].last?.rank, .ace)
        XCTAssertEqual(engine.score, GameMove.wasteToFoundation.scoreDelta)
    }

    func testMoveTableauToFoundationRevealsFaceDownCard() {
        engine.tableau[0] = [
            Card(suit: .spades, rank: .two, isFaceUp: false),
            Card(suit: .clubs, rank: .ace, isFaceUp: true)
        ]

        XCTAssertTrue(engine.moveTableauToFoundation(column: 0))
        XCTAssertEqual(engine.foundations[0].last?.rank, .ace)
        XCTAssertEqual(engine.tableau[0].count, 1)
        XCTAssertEqual(engine.tableau[0].last?.isFaceUp, true, "移走顶牌后应翻开下层暗牌")
    }

    func testMoveFoundationToTableauPenalizesScore() {
        engine.foundations[0] = [Card(suit: .hearts, rank: .six, isFaceUp: true)]
        engine.tableau[0] = [Card(suit: .spades, rank: .seven, isFaceUp: true)]

        let scoreBefore = engine.score
        XCTAssertTrue(engine.moveFoundationToTableau(pile: 0, column: 0))
        XCTAssertEqual(engine.tableau[0].last?.rank, .six)
        XCTAssertEqual(engine.score, scoreBefore + GameMove.foundationToTableau(pile: 0, column: 0).scoreDelta)
    }

    func testMoveTableauToTableauMovesRun() {
        engine.tableau[0] = [Card(suit: .spades, rank: .king, isFaceUp: true)]
        engine.tableau[1] = [
            Card(suit: .clubs, rank: .jack, isFaceUp: false),
            Card(suit: .hearts, rank: .queen, isFaceUp: true)
        ]

        XCTAssertTrue(engine.moveTableauToTableau(from: 1, to: 0, count: 1))
        XCTAssertEqual(engine.tableau[0].count, 2)
        XCTAssertEqual(engine.tableau[0].last?.rank, .queen)
        XCTAssertEqual(engine.tableau[1].count, 1)
        XCTAssertEqual(engine.moves, 1)
    }

    // MARK: - 撤销

    func testUndoRestoresPreviousState() {
        let stockBefore = engine.stock
        let wasteBefore = engine.waste

        engine.drawFromStock()
        XCTAssertEqual(engine.stock.count, stockBefore.count - 1)

        XCTAssertTrue(engine.undo())
        XCTAssertEqual(engine.stock, stockBefore)
        XCTAssertEqual(engine.waste, wasteBefore)
        XCTAssertEqual(engine.moves, 0)
    }

    func testUndoDisabledWhenConfigDisallows() {
        engine.updateConfig(GameConfig(
            drawMode: .drawOne,
            enableUndo: false,
            enableAnimations: true,
            enableSound: true
        ))
        engine.newGame()
        engine.drawFromStock()

        XCTAssertFalse(engine.canUndo)
        XCTAssertFalse(engine.undo())
    }

    // MARK: - 胜利判定与自动完成

    func testGameWonWhenAllFoundationsComplete() {
        var fullPiles: [[Card]] = []
        for suit in Suit.allCases {
            fullPiles.append(Rank.allCases.map { Card(suit: suit, rank: $0, isFaceUp: true) })
        }
        engine.foundations = fullPiles

        engine.drawFromStock()

        XCTAssertTrue(engine.isGameWon)
    }

    func testCanAutoCompleteRequiresEmptyStockAndWaste() {
        XCTAssertFalse(engine.canAutoComplete())

        engine.stock = []
        engine.waste = []
        engine.tableau = Array(repeating: [], count: 7)

        XCTAssertTrue(engine.canAutoComplete())
    }

    func testAutoCompleteStepMovesWasteAceToFoundation() {
        engine.stock = []
        engine.waste = [Card(suit: .diamonds, rank: .ace, isFaceUp: true)]
        engine.tableau = Array(repeating: [], count: 7)

        XCTAssertTrue(engine.autoCompleteStep())
        XCTAssertEqual(engine.foundations[0].last?.rank, .ace)
    }

    // MARK: - 其他

    func testFormattedTime() {
        engine.elapsedTime = 0
        XCTAssertEqual(engine.formattedTime, "00:00")

        engine.elapsedTime = 65
        XCTAssertEqual(engine.formattedTime, "01:05")
    }
}
