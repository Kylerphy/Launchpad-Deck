import SwiftUI

// MARK: - Typography (Helvetica Neue, multiple weights)

extension Font {
    /// Helvetica Neue at the given size/weight. The design uses plain Helvetica
    /// with varying weights (no rounded system font).
    static func helv(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name: String
        switch weight {
        case .black, .heavy, .bold:        name = "HelveticaNeue-Bold"
        case .semibold, .medium:           name = "HelveticaNeue-Medium"
        case .light, .ultraLight, .thin:   name = "HelveticaNeue-Light"
        default:                           name = "HelveticaNeue"
        }
        return .custom(name, size: size)
    }
}

// MARK: - Palette

enum Palette {
    static let textPrimary   = Color.white
    static let textSecondary = Color.white.opacity(0.55)
    static let fieldStroke   = Color.white.opacity(0.10)
    static let panelStroke   = Color.white.opacity(0.12)
    static let padStroke     = Color.white.opacity(0.30)
    static let accent        = Color(red: 0.36, green: 0.55, blue: 1.0)
}

// MARK: - Liquid-glass panel

/// Panel backed by Apple's real Liquid Glass (`glassEffect`, macOS 26+).
/// No custom sheen/shadow — the system material is left exactly as Apple draws it.
struct GlassPanel<Content: View>: View {
    private let radius: CGFloat
    private let content: Content

    init(radius: CGFloat = 28, @ViewBuilder content: () -> Content) {
        self.radius = radius
        self.content = content()
    }

    var body: some View {
        content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}
