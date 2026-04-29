import SwiftUI

struct AudioLevelMeterView: View {
    let level: Double
    let isActive: Bool

    private let barCount = 28

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            ForEach(0..<barCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 3)
                    .fill(barColor(for: index))
                    .frame(height: barHeight(for: index))
                    .frame(maxHeight: .infinity, alignment: .center)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.easeOut(duration: 0.12), value: level)
        .opacity(isActive ? 1 : 0.45)
    }

    private func barHeight(for index: Int) -> CGFloat {
        let position = Double(index) / Double(max(barCount - 1, 1))
        let shaped = sin(position * .pi)
        let dynamic = max(0.08, level)
        return CGFloat(14 + shaped * dynamic * 72)
    }

    private func barColor(for index: Int) -> Color {
        let threshold = Int(level * Double(barCount))
        if index < threshold {
            return .blue
        }
        return Color(.systemGray4)
    }
}
