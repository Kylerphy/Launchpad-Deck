import SwiftUI

/// A single pad cell. Empty pads are transparent with a thin white border;
/// assigned pads glow in their LED color. A rainbow can wash over them on launch.
struct PadView: View {
    let binding: PadBinding
    let isSelected: Bool
    let isPressed: Bool
    let corner: CGFloat
    var introColor: Color = .clear
    var introIntensity: Double = 0

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        shape
            .fill(fillColor)
            .overlay(shape.fill(introColor).opacity(introIntensity).blendMode(.plusLighter))
            .overlay(
                shape.strokeBorder(borderColor, lineWidth: isSelected ? 2 : 1)
            )
            .overlay(
                Text(label)
                    .font(.helv(corner * 0.62, .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                    .padding(corner * 0.4)
            )
            .shadow(color: glow, radius: isLit ? 10 : 0)
            .contentShape(shape)
            .animation(.easeOut(duration: 0.12), value: isPressed)
    }

    private var isLit: Bool {
        if isPressed { return true }
        if let c = binding.color, c.on { return true }
        return false
    }

    private var fillColor: Color {
        if isPressed { return .white }
        if let c = binding.color, c.on { return c.swatch }
        return Color.white.opacity(0.04)          // empty = barely-there, transparent
    }

    private var borderColor: Color {
        if isSelected { return .white.opacity(0.95) }
        return Palette.padStroke
    }

    private var glow: Color {
        if isPressed { return .white.opacity(0.6) }
        if let c = binding.color, c.on { return c.swatch.opacity(0.55) }
        return .clear
    }

    private var label: String {
        if !binding.label.isEmpty { return binding.label }
        if case .none = binding.action { return "" }
        return binding.action.summary
    }
}
