import SwiftUI

/// The 8x8 Launchpad grid: a square block centered in the available space.
/// On first launch a rainbow wave sweeps diagonally across the pads.
struct GridView: View {
    @EnvironmentObject var deck: DeckViewModel
    @State private var introProgress: Double = 0

    var body: some View {
        GeometryReader { geo in
            let outer = min(geo.size.width, geo.size.height)
            let gap = outer * 0.022
            let cell = (outer - gap * 7) / 8
            let corner = cell * 0.18

            VStack(spacing: gap) {
                ForEach(0..<8, id: \.self) { row in
                    HStack(spacing: gap) {
                        ForEach(0..<8, id: \.self) { col in
                            let idx = row * 8 + col
                            let intro = introTint(row: row, col: col)
                            PadView(
                                binding: deck.binding(at: idx),
                                isSelected: deck.selectedPad == idx,
                                isPressed: deck.lastPressed == idx,
                                corner: corner,
                                introColor: intro.color,
                                introIntensity: intro.intensity
                            )
                            .frame(width: cell, height: cell)
                            .onTapGesture { deck.selectedPad = idx }
                        }
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear(perform: runIntro)
    }

    /// Rainbow wave: a band of color travels along the (row+col) diagonal once.
    private func introTint(row: Int, col: Int) -> (color: Color, intensity: Double) {
        guard introProgress > 0, introProgress < 1 else { return (.clear, 0) }
        let diag = Double(row + col)              // 0...14
        let wave = introProgress * 18 - 2         // sweeps -2 → 16
        let intensity = max(0, 1 - abs(diag - wave) / 2.2)
        let hue = diag / 14
        return (Color(hue: hue, saturation: 0.9, brightness: 1), intensity * 0.9)
    }

    private func runIntro() {
        guard introProgress == 0 else { return }   // play only once per launch
        Task { @MainActor in
            let steps = 70
            let total = 1.7
            for s in 1...steps {
                introProgress = Double(s) / Double(steps)
                try? await Task.sleep(nanoseconds: UInt64(total / Double(steps) * 1_000_000_000))
            }
            introProgress = 1
        }
    }
}
