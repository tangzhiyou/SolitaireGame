import Foundation

enum GameMove: Codable, Sendable {
    case drawFromStock
    case recycleWaste
    case wasteToTableau(column: Int)
    case wasteToFoundation
    case tableauToTableau(from: Int, to: Int, count: Int)
    case tableauToFoundation(column: Int)
    case foundationToTableau(pile: Int, column: Int)
    case flipTableauCard(column: Int)
    case autoComplete

    var scoreDelta: Int {
        switch self {
        case .drawFromStock: return 0
        case .recycleWaste: return 0
        case .wasteToTableau: return 5
        case .wasteToFoundation: return 10
        case .tableauToTableau: return 0
        case .tableauToFoundation: return 10
        case .foundationToTableau: return -15
        case .flipTableauCard: return 5
        case .autoComplete: return 0
        }
    }
}

struct MoveRecord: Codable, Sendable {
    let move: GameMove
    let previousState: GameStateSnapshot
    let scoreBefore: Int
}

struct GameStateSnapshot: Codable, Sendable {
    var stock: [Card]
    var waste: [Card]
    var foundations: [[Card]]
    var tableau: [[Card]]
}
