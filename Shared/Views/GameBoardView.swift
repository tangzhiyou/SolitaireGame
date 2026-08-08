import SwiftUI
import SwiftData

struct GameBoardView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var viewModel: GameViewModel
    @State private var settings: GameSettings?

    private let cardSpacing: CGFloat = 4
    private let faceDownOffset: CGFloat = 16
    private let faceUpOffset: CGFloat = 28

    var body: some View {
        GeometryReader { geo in
            ScrollView([.vertical, .horizontal]) {
                VStack(spacing: 20) {
                    topRow
                    Divider().padding(.horizontal)
                    tableauRow
                }
                .padding(.vertical, 20)
                .padding(.horizontal, 24)
                .frame(maxWidth: 720)
                .frame(minWidth: geo.size.width, minHeight: geo.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(backgroundGradient)
            .onDrop(of: [.text], delegate: BackgroundDropDelegate(viewModel: viewModel))
            .overlay {
                if viewModel.showWinCelebration {
                    WinCelebrationView(
                        score: viewModel.engine.score,
                        time: viewModel.engine.formattedTime,
                        moves: viewModel.engine.moves
                    ) {
                        viewModel.showWinCelebration = false
                        viewModel.saveRecord(isWin: true, context: modelContext)
                        startNewGame()
                    }
                    .transition(.opacity.combined(with: .scale))
                }
            }
            .animation(.easeInOut, value: viewModel.showWinCelebration)
        }
        .navigationTitle("纸牌")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar { toolbarContent }
        .onAppear { loadSettingsAndStart() }
    }

    // MARK: - Top Row: Stock, Waste, and Foundations

    private var topRow: some View {
        HStack(spacing: 12) {
            stockPile
            wastePile
            Spacer()
            ForEach(0..<4, id: \.self) { i in
                foundationPile(index: i)
            }
        }
    }

    private var stockPile: some View {
        Group {
            if viewModel.engine.stock.isEmpty {
                ZStack {
                    EmptyPileView(symbol: "↻")
                        .onTapGesture { viewModel.engine.drawFromStock() }
                }
            } else {
                CardView(card: Card(suit: .spades, rank: .ace, isFaceUp: false))
                    .onTapGesture { viewModel.engine.drawFromStock() }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockPile")
    }

    private var wastePile: some View {
        ZStack {
            if viewModel.engine.waste.isEmpty {
                EmptyPileView(symbol: nil)
            } else {
                let visibleCards = Array(viewModel.engine.waste.suffix(viewModel.engine.config.drawMode == .drawThree ? 3 : 1))
                ForEach(Array(visibleCards.enumerated()), id: \.element.id) { offset, card in
                    CardView(card: card)
                        .opacity(viewModel.isDragging(card: card) ? 0 : 1)
                        .offset(x: CGFloat(offset) * 18)
                        .zIndex(Double(offset))
                        .onTapGesture(count: 2) {
                            viewModel.handleDoubleTap(card: card)
                        }
                        .onDrag {
                            if offset == visibleCards.count - 1 {
                                viewModel.startDrag(from: .waste, cards: [card])
                                return NSItemProvider(object: card.id.uuidString as NSString)
                            }
                            return NSItemProvider()
                        } preview: {
                            CardView(card: card, isDragging: true)
                                .padding(12)
                                .frame(width: 94, height: 124)
                        }
                }
            }
        }
        .frame(minWidth: 70, minHeight: 100)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("wastePile")
    }

    private func foundationPile(index: Int) -> some View {
        ZStack {
            if viewModel.engine.foundations[index].isEmpty {
                EmptyPileView(symbol: foundationSymbol(index))
                    .onDrop(of: [.text], delegate: FoundationDropDelegate(pile: index, viewModel: viewModel))
            } else {
                CardView(card: viewModel.engine.foundations[index].last!)
                    .onDrop(of: [.text], delegate: FoundationDropDelegate(pile: index, viewModel: viewModel))
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("foundation_\(index)")
    }

    private func foundationSymbol(_ index: Int) -> String {
        ["♠", "♥", "♦", "♣"][index]
    }

    // MARK: - Tableau

    private var tableauRow: some View {
        HStack(alignment: .top, spacing: 14) {
            ForEach(0..<7, id: \.self) { col in
                tableauColumn(col)
            }
        }
    }

    private func tableauColumn(_ col: Int) -> some View {
        ZStack(alignment: .top) {
            if viewModel.engine.tableau[col].isEmpty {
                EmptyPileView(symbol: "K")
                    .onDrop(of: [.text], delegate: TableauDropDelegate(column: col, viewModel: viewModel))
            } else {
                ForEach(Array(viewModel.engine.tableau[col].enumerated()), id: \.element.id) { index, card in
                    cardInTableau(card: card, column: col, index: index)
                        .offset(y: cardOffset(column: col, index: index))
                        .zIndex(Double(index))
                }
            }
        }
        .frame(minHeight: CGFloat(viewModel.engine.tableau[col].count) * faceUpOffset + 100)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tableau_\(col)")
    }

    private func cardInTableau(card: Card, column: Int, index: Int) -> some View {
        CardView(card: card)
            .opacity(viewModel.isDragging(card: card) ? 0 : 1)
            .onTapGesture(count: 2) {
                if card.isFaceUp {
                    viewModel.handleDoubleTap(card: card)
                }
            }
            .onDrag {
                if card.isFaceUp {
                    let cards = viewModel.engine.getFaceUpCards(in: column, from: index)
                    viewModel.startDrag(from: .tableau(column: column, cardIndex: index), cards: cards)
                    return NSItemProvider(object: card.id.uuidString as NSString)
                }
                return NSItemProvider()
            } preview: {
                DragStackPreview(cards: viewModel.engine.getFaceUpCards(in: column, from: index), faceUpOffset: faceUpOffset)
            }
            .onDrop(of: [.text], delegate: TableauDropDelegate(column: column, viewModel: viewModel))
    }

    private func cardOffset(column: Int, index: Int) -> CGFloat {
        var offset: CGFloat = 0
        let cards = viewModel.engine.tableau[column]
        for i in 0..<index {
            if i < cards.count {
                offset += cards[i].isFaceUp ? faceUpOffset : faceDownOffset
            }
        }
        return offset
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                viewModel.engine.undo()
            } label: {
                Label("撤销", systemImage: "arrow.uturn.backward")
            }
            .disabled(!viewModel.engine.canUndo)
            .accessibilityIdentifier("undoButton")

            Button {
                viewModel.tryAutoComplete()
            } label: {
                Label("自动完成", systemImage: "wand.and.stars")
            }
            .disabled(!viewModel.canAutoComplete)
            .accessibilityIdentifier("autoCompleteButton")

            Button {
                viewModel.showNewGameConfirm = true
            } label: {
                Label("新游戏", systemImage: "arrow.clockwise")
            }
            .accessibilityIdentifier("newGameButton")
        }
    }

    // MARK: - Helpers

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [Color(red: 0.1, green: 0.4, blue: 0.2), Color(red: 0.05, green: 0.3, blue: 0.15)],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private func loadSettingsAndStart() {
        if ProcessInfo.processInfo.arguments.contains("--ui-testing") {
            viewModel.startNewGame(config: .default)
            return
        }
        let config = viewModel.loadSettings(from: modelContext)
        viewModel.startNewGame(config: config)
    }

    private func startNewGame() {
        let config = viewModel.loadSettings(from: modelContext)
        viewModel.startNewGame(config: config)
    }
}

private struct DragStackPreview: View {
    let cards: [Card]
    let faceUpOffset: CGFloat

    var body: some View {
        ZStack(alignment: .top) {
            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                CardView(card: card, isDragging: true)
                    .offset(y: CGFloat(index) * faceUpOffset)
                    .zIndex(Double(index))
            }
        }
        .padding(12)
        .frame(width: 94, height: 100 + CGFloat(max(cards.count - 1, 0)) * faceUpOffset + 24)
    }
}

// MARK: - Drop Delegates

struct BackgroundDropDelegate: DropDelegate {
    let viewModel: GameViewModel

    func performDrop(info: DropInfo) -> Bool {
        viewModel.endDrag()
        return false
    }
}

struct TableauDropDelegate: DropDelegate {
    let column: Int
    let viewModel: GameViewModel

    func performDrop(info: DropInfo) -> Bool {
        viewModel.dropOnTableau(column: column)
    }

    func dropEntered(info: DropInfo) {}
    func dropExited(info: DropInfo) {}
}

struct FoundationDropDelegate: DropDelegate {
    let pile: Int
    let viewModel: GameViewModel

    func performDrop(info: DropInfo) -> Bool {
        viewModel.dropOnFoundation(pile: pile)
    }

    func dropEntered(info: DropInfo) {}
    func dropExited(info: DropInfo) {}
}
