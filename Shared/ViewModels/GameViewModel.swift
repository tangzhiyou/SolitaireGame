import Foundation
import SwiftData
import SwiftUI

enum DragSource: Equatable {
    case waste
    case tableau(column: Int, cardIndex: Int)
    case foundation(pile: Int)
}

@Observable
final class GameViewModel {
    let engine: GameEngine
    var dragSource: DragSource?
    var selectedCards: [Card] = []
    var showWinCelebration = false
    var showNewGameConfirm = false

    private var settings: GameSettings?

    init(engine: GameEngine) {
        self.engine = engine
    }

    func startNewGame(config: GameConfig) {
        engine.updateConfig(config)
        engine.newGame()
        showWinCelebration = false
        dragSource = nil
        selectedCards = []
    }

    func loadSettings(from context: ModelContext) -> GameConfig {
        let descriptor = FetchDescriptor<GameSettings>()
        if let existing = try? context.fetch(descriptor).first {
            settings = existing
            return existing.gameConfig
        } else {
            let new = GameSettings()
            context.insert(new)
            settings = new
            return new.gameConfig
        }
    }

    func saveRecord(isWin: Bool, context: ModelContext) {
        let record = GameRecord(
            date: Date(),
            drawMode: engine.isGameWon ? (settings?.drawMode ?? 1) : (settings?.drawMode ?? 1),
            isWin: isWin,
            score: engine.score,
            moves: engine.moves,
            elapsedTime: engine.elapsedTime
        )
        context.insert(record)
    }

    func handleDoubleTap(card: Card) {
        if let cardInWaste = engine.waste.last, cardInWaste.id == card.id {
            if engine.moveWasteToFoundation() {
                onWinCheck()
                return
            }
        }

        if let location = engine.findCardInTableau(card.id) {
            let isLastCard = location.index == engine.tableau[location.column].count - 1
            if isLastCard {
                if engine.moveTableauToFoundation(column: location.column) {
                    onWinCheck()
                }
            }
        }
    }

    func startDrag(from source: DragSource, cards: [Card]) {
        dragSource = source
        selectedCards = cards
    }

    func endDrag() {
        dragSource = nil
        selectedCards = []
    }

    func isDragging(card: Card) -> Bool {
        selectedCards.contains(where: { $0.id == card.id })
    }

    func dropOnTableau(column: Int) -> Bool {
        guard let source = dragSource else { return false }
        var success = false

        switch source {
        case .waste:
            success = engine.moveWasteToTableau(column: column)
        case .tableau(let fromCol, let cardIndex):
            let count = engine.tableau[fromCol].count - cardIndex
            if fromCol != column {
                success = engine.moveTableauToTableau(from: fromCol, to: column, count: count)
            }
        case .foundation(let pile):
            success = engine.moveFoundationToTableau(pile: pile, column: column)
        }

        if success { onWinCheck() }
        endDrag()
        return success
    }

    func dropOnFoundation(pile: Int) -> Bool {
        guard let source = dragSource else { return false }
        var success = false

        switch source {
        case .waste:
            success = engine.moveWasteToFoundation()
        case .tableau(let column, let cardIndex):
            let isLastCard = cardIndex == engine.tableau[column].count - 1
            if isLastCard {
                success = engine.moveTableauToFoundation(column: column)
            }
        case .foundation:
            break
        }

        if success { onWinCheck() }
        endDrag()
        return success
    }

    private func onWinCheck() {
        if engine.isGameWon {
            showWinCelebration = true
        }
    }

    func tryAutoComplete() {
        if engine.canAutoComplete() {
            Task { @MainActor in
                await engine.runAutoComplete()
                onWinCheck()
            }
        }
    }

    var canAutoComplete: Bool {
        engine.canAutoComplete()
    }
}
