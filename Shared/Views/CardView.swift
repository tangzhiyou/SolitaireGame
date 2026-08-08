import SwiftUI

struct CardView: View {
    let card: Card
    var isDragging: Bool = false

    private let cardWidth: CGFloat = 70
    private let cardHeight: CGFloat = 100

    var body: some View {
        if card.isFaceUp {
            faceUpView
        } else {
            faceDownView
        }
    }

    private var faceUpView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(.white)
                .shadow(color: isDragging ? .black.opacity(0.3) : .black.opacity(0.1),
                        radius: isDragging ? 8 : 2,
                        x: isDragging ? 4 : 1,
                        y: isDragging ? 4 : 1)

            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.3), lineWidth: 0.5)

            VStack {
                HStack {
                    VStack(spacing: 0) {
                        Text(card.rank.display)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                        Text(card.suit.symbol)
                            .font(.system(size: 12))
                    }
                    .foregroundStyle(colorForSuit)
                    Spacer()
                }
                .padding(.top, 6)
                .padding(.leading, 6)

                Spacer()

                Text(card.suit.symbol)
                    .font(.system(size: 28))
                    .foregroundStyle(colorForSuit)

                Spacer()

                HStack {
                    Spacer()
                    VStack(spacing: 0) {
                        Text(card.rank.display)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .rotationEffect(.degrees(180))
                        Text(card.suit.symbol)
                            .font(.system(size: 12))
                            .rotationEffect(.degrees(180))
                    }
                    .foregroundStyle(colorForSuit)
                }
                .padding(.bottom, 6)
                .padding(.trailing, 6)
            }
        }
        .frame(width: cardWidth, height: cardHeight)
        .scaleEffect(isDragging ? 1.05 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isDragging)
    }

    private var faceDownView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.8), Color.blue.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.1), radius: 2, x: 1, y: 1)

            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.white.opacity(0.3), lineWidth: 1)
                .padding(4)

            RoundedRectangle(cornerRadius: 4)
                .fill(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.4), Color.indigo.opacity(0.3)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .padding(8)

            Image(systemName: "diamond.fill")
                .font(.system(size: 20))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(width: cardWidth, height: cardHeight)
    }

    private var colorForSuit: Color {
        card.suit.color == .red ? .red : .primary
    }
}

struct EmptyPileView: View {
    let symbol: String?
    var isHighlighted: Bool = false

    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .strokeBorder(
                isHighlighted ? Color.accentColor : Color.gray.opacity(0.4),
                style: StrokeStyle(lineWidth: isHighlighted ? 2 : 1.5, dash: [6, 3])
            )
            .overlay {
                if let symbol {
                    Text(symbol)
                        .font(.system(size: 22))
                        .foregroundStyle(Color.gray.opacity(0.3))
                }
            }
            .frame(width: 70, height: 100)
    }
}

extension View {
    func strokeBorder(_ color: Color, style: StrokeStyle) -> some View {
        self.overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(color, style: style)
        )
    }
}
