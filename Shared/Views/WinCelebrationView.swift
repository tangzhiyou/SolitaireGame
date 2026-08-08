import SwiftUI

struct WinCelebrationView: View {
    let score: Int
    let time: String
    let moves: Int
    let onNewGame: () -> Void

    @State private var showContent = false
    @State private var confettiOffset: CGFloat = -600

    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            confettiLayer

            VStack(spacing: 24) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.yellow)
                    .shadow(color: .yellow.opacity(0.5), radius: 20)

                Text("🎉 恭喜获胜！")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                HStack(spacing: 40) {
                    statItem(title: "得分", value: "\(score)")
                    statItem(title: "用时", value: time)
                    statItem(title: "步数", value: "\(moves)")
                }

                HStack(spacing: 16) {
                    Button("新游戏") {
                        onNewGame()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            }
            .padding(40)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
            .shadow(radius: 20)
            .scaleEffect(showContent ? 1.0 : 0.8)
            .opacity(showContent ? 1.0 : 0.0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                showContent = true
            }
            withAnimation(.easeOut(duration: 1.5)) {
                confettiOffset = 600
            }
        }
    }

    private func statItem(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
        }
    }

    private var confettiLayer: some View {
        ZStack {
            ForEach(0..<30, id: \.self) { i in
                confettiPiece(index: i)
            }
        }
    }

    private func confettiPiece(index: Int) -> some View {
        let colors: [Color] = [.red, .blue, .green, .yellow, .orange, .purple, .pink]
        let color = colors[index % colors.count]
        let x = CGFloat.random(in: -200...200)
        let rotation = Double.random(in: 0...360)
        let size = CGFloat.random(in: 6...14)

        return Rectangle()
            .fill(color)
            .frame(width: size, height: size * 1.5)
            .rotationEffect(.degrees(rotation))
            .offset(x: x, y: confettiOffset + CGFloat(index) * 40)
    }
}
