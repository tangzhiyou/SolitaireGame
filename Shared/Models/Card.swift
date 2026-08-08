import Foundation

enum Suit: Int, Codable, CaseIterable, Sendable {
    case hearts, diamonds, clubs, spades

    var color: CardColor {
        switch self {
        case .hearts, .diamonds: return .red
        case .clubs, .spades: return .black
        }
    }

    var symbol: String {
        switch self {
        case .hearts: return "♥"
        case .diamonds: return "♦"
        case .clubs: return "♣"
        case .spades: return "♠"
        }
    }

    var name: String {
        switch self {
        case .hearts: return "红心"
        case .diamonds: return "方块"
        case .clubs: return "梅花"
        case .spades: return "黑桃"
        }
    }
}

enum CardColor: Sendable {
    case red, black
}

enum Rank: Int, Codable, CaseIterable, Sendable {
    case ace = 1, two, three, four, five, six, seven
    case eight, nine, ten, jack, queen, king

    var display: String {
        switch self {
        case .ace: return "A"
        case .two: return "2"
        case .three: return "3"
        case .four: return "4"
        case .five: return "5"
        case .six: return "6"
        case .seven: return "7"
        case .eight: return "8"
        case .nine: return "9"
        case .ten: return "10"
        case .jack: return "J"
        case .queen: return "Q"
        case .king: return "K"
        }
    }

    var foundationValue: Int {
        rawValue
    }
}

struct Card: Identifiable, Equatable, Hashable, Codable, Sendable {
    let id: UUID
    let suit: Suit
    let rank: Rank
    var isFaceUp: Bool

    init(suit: Suit, rank: Rank, isFaceUp: Bool = false) {
        self.id = UUID()
        self.suit = suit
        self.rank = rank
        self.isFaceUp = isFaceUp
    }

    var color: CardColor { suit.color }
}
