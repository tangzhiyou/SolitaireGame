import Foundation

enum DrawMode: Int, Codable, CaseIterable, Sendable {
    case drawOne = 1
    case drawThree = 3

    var displayName: String {
        switch self {
        case .drawOne: return "翻1张"
        case .drawThree: return "翻3张"
        }
    }
}

struct GameConfig: Codable, Sendable {
    var drawMode: DrawMode
    var enableUndo: Bool
    var enableAnimations: Bool
    var enableSound: Bool

    static let `default` = GameConfig(
        drawMode: .drawOne,
        enableUndo: true,
        enableAnimations: true,
        enableSound: true
    )
}
