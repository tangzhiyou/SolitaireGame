import Foundation

@Observable
final class GameEngine {
    var stock: [Card] = []
    var waste: [Card] = []
    var foundations: [[Card]] = Array(repeating: [], count: 4)
    var tableau: [[Card]] = Array(repeating: [], count: 7)
    var score: Int = 0
    var moves: Int = 0
    var elapsedTime: TimeInterval = 0
    var isGameWon: Bool = false
    var isAutoCompleting: Bool = false

    private var undoStack: [MoveRecord] = []
    private(set) var config: GameConfig
    private var timerTask: Task<Void, Never>?
    private var gameStartTime: Date?

    init(config: GameConfig = .default) {
        self.config = config
    }

    func updateConfig(_ config: GameConfig) {
        self.config = config
    }

    func newGame() {
        stopTimer()
        var deck = createDeck()
        deck.shuffle()

        stock = []
        waste = []
        foundations = Array(repeating: [], count: 4)
        tableau = Array(repeating: [], count: 7)
        score = 0
        moves = 0
        elapsedTime = 0
        isGameWon = false
        isAutoCompleting = false
        undoStack = []

        for col in 0..<7 {
            for row in 0...col {
                var card = deck.removeLast()
                card.isFaceUp = (row == col)
                tableau[col].append(card)
            }
        }

        stock = deck
        startTimer()
    }

    func startTimer() {
        gameStartTime = Date()
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self, let start = self.gameStartTime else { break }
                if !Task.isCancelled {
                    self.elapsedTime = Date().timeIntervalSince(start)
                }
            }
        }
    }

    func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
        gameStartTime = nil
    }

    private func createDeck() -> [Card] {
        var cards: [Card] = []
        for suit in Suit.allCases {
            for rank in Rank.allCases {
                cards.append(Card(suit: suit, rank: rank))
            }
        }
        return cards
    }

    // MARK: - Snapshot

    private func snapshot() -> GameStateSnapshot {
        GameStateSnapshot(
            stock: stock,
            waste: waste,
            foundations: foundations,
            tableau: tableau
        )
    }

    private func restore(_ snap: GameStateSnapshot) {
        stock = snap.stock
        waste = snap.waste
        foundations = snap.foundations
        tableau = snap.tableau
    }

    // MARK: - Draw from stock

    func drawFromStock() {
        let snap = snapshot()
        let scoreBefore = score

        if stock.isEmpty {
            guard !waste.isEmpty else { return }
            stock = waste.reversed().map { Card(suit: $0.suit, rank: $0.rank, isFaceUp: false) }
            waste = []
        } else {
            let drawCount = min(config.drawMode.rawValue, stock.count)
            for _ in 0..<drawCount {
                var card = stock.removeLast()
                card.isFaceUp = true
                waste.append(card)
            }
        }

        undoStack.append(MoveRecord(move: .drawFromStock, previousState: snap, scoreBefore: scoreBefore))
        moves += 1
        checkWin()
    }

    // MARK: - Move waste card

    func moveWasteToTableau(column: Int) -> Bool {
        guard let card = waste.last else { return false }
        guard canPlaceOnTableau(card, column: column) else { return false }

        let snap = snapshot()
        let scoreBefore = score

        waste.removeLast()
        tableau[column].append(card)
        score += GameMove.wasteToTableau(column: column).scoreDelta

        undoStack.append(MoveRecord(move: .wasteToTableau(column: column), previousState: snap, scoreBefore: scoreBefore))
        moves += 1
        checkWin()
        return true
    }

    func moveWasteToFoundation() -> Bool {
        guard let card = waste.last else { return false }
        guard let pileIndex = findFoundationPile(for: card) else { return false }

        let snap = snapshot()
        let scoreBefore = score

        waste.removeLast()
        foundations[pileIndex].append(card)
        score += GameMove.wasteToFoundation.scoreDelta

        undoStack.append(MoveRecord(move: .wasteToFoundation, previousState: snap, scoreBefore: scoreBefore))
        moves += 1
        checkWin()
        return true
    }

    // MARK: - Move tableau cards

    func moveTableauToTableau(from: Int, to: Int, count: Int) -> Bool {
        guard from != to, from >= 0, from < 7, to >= 0, to < 7 else { return false }
        guard tableau[from].count >= count, count > 0 else { return false }

        let startIndex = tableau[from].count - count
        let movingCards = Array(tableau[from][startIndex...])
        guard let topCard = movingCards.first, topCard.isFaceUp else { return false }
        guard canPlaceOnTableau(topCard, column: to) else { return false }

        let snap = snapshot()
        let scoreBefore = score

        tableau[from].removeLast(count)
        tableau[to].append(contentsOf: movingCards)
        revealTopCard(column: from)

        undoStack.append(MoveRecord(move: .tableauToTableau(from: from, to: to, count: count), previousState: snap, scoreBefore: scoreBefore))
        moves += 1
        checkWin()
        return true
    }

    func moveTableauToFoundation(column: Int) -> Bool {
        guard let card = tableau[column].last else { return false }
        guard let pileIndex = findFoundationPile(for: card) else { return false }

        let snap = snapshot()
        let scoreBefore = score

        tableau[column].removeLast()
        foundations[pileIndex].append(card)
        score += GameMove.tableauToFoundation(column: column).scoreDelta
        revealTopCard(column: column)

        undoStack.append(MoveRecord(move: .tableauToFoundation(column: column), previousState: snap, scoreBefore: scoreBefore))
        moves += 1
        checkWin()
        return true
    }

    func moveFoundationToTableau(pile: Int, column: Int) -> Bool {
        guard let card = foundations[pile].last else { return false }
        guard canPlaceOnTableau(card, column: column) else { return false }

        let snap = snapshot()
        let scoreBefore = score

        foundations[pile].removeLast()
        tableau[column].append(card)
        score += GameMove.foundationToTableau(pile: pile, column: column).scoreDelta

        undoStack.append(MoveRecord(move: .foundationToTableau(pile: pile, column: column), previousState: snap, scoreBefore: scoreBefore))
        moves += 1
        checkWin()
        return true
    }

    // MARK: - Undo

    func undo() {
        guard config.enableUndo, let record = undoStack.popLast() else { return }
        restore(record.previousState)
        score = record.scoreBefore
        if moves > 0 { moves -= 1 }
        isGameWon = false
    }

    var canUndo: Bool {
        config.enableUndo && !undoStack.isEmpty
    }

    // MARK: - Auto Complete

    func canAutoComplete() -> Bool {
        guard stock.isEmpty, waste.isEmpty else { return false }
        for col in tableau {
            if let last = col.last, !last.isFaceUp { return false }
        }
        return true
    }

    func autoCompleteStep() -> Bool {
        for pileIndex in 0..<4 {
            if let card = foundations[pileIndex].last, card.rank == .king {
                continue
            }
        }

        // Try waste to foundation
        if let card = waste.last, findFoundationPile(for: card) != nil {
            return moveWasteToFoundation()
        }

        // Try tableau to foundation
        for col in 0..<7 {
            if let card = tableau[col].last, findFoundationPile(for: card) != nil {
                if moveTableauToFoundation(column: col) {
                    return true
                }
            }
        }

        return false
    }

    func runAutoComplete() async {
        isAutoCompleting = true
        defer { isAutoCompleting = false }

        while !Task.isCancelled && !isGameWon {
            if !autoCompleteStep() { break }
            try? await Task.sleep(for: .milliseconds(150))
        }
    }

    // MARK: - Helpers

    private func revealTopCard(column: Int) {
        if var lastCard = tableau[column].last, !lastCard.isFaceUp {
            lastCard.isFaceUp = true
            tableau[column][tableau[column].count - 1] = lastCard
            score += GameMove.flipTableauCard(column: column).scoreDelta
        }
    }

    func canPlaceOnTableau(_ card: Card, column: Int) -> Bool {
        if tableau[column].isEmpty {
            return card.rank == .king
        }
        guard let topCard = tableau[column].last else { return false }
        guard topCard.isFaceUp else { return false }
        return card.color != topCard.color && card.rank.rawValue == topCard.rank.rawValue - 1
    }

    private func findFoundationPile(for card: Card) -> Int? {
        for i in 0..<4 {
            if foundations[i].isEmpty {
                if card.rank == .ace { return i }
            } else if let top = foundations[i].last {
                if top.suit == card.suit && card.rank.rawValue == top.rank.rawValue + 1 {
                    return i
                }
            }
        }
        return nil
    }

    private func checkWin() {
        isGameWon = foundations.allSatisfy { $0.count == 13 }
        if isGameWon {
            stopTimer()
        }
    }

    func getFaceUpCards(in column: Int, from index: Int) -> [Card] {
        guard index >= 0, index < tableau[column].count else { return [] }
        return Array(tableau[column][index...])
    }

    func findCardInTableau(_ cardId: UUID) -> (column: Int, index: Int)? {
        for col in 0..<7 {
            for (idx, card) in tableau[col].enumerated() {
                if card.id == cardId && card.isFaceUp {
                    return (col, idx)
                }
            }
        }
        return nil
    }

    var formattedTime: String {
        let minutes = Int(elapsedTime) / 60
        let seconds = Int(elapsedTime) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
