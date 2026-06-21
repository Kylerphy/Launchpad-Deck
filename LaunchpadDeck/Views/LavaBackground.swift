import SwiftUI

/// The supplied artwork (`Sfondo.png`) with a slow, subtle brightness "breathing"
/// so the light feels alive — the lava effect, without altering the colors.
/// Fills whatever frame it is given (used both as window filler and canvas backdrop).
struct LavaBackground: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let pulse = 1.0 + 0.04 * sin(t * (2 * .pi / 14))   // ~±4% over ~14s
            Image("Sfondo")
                .resizable()
                .scaledToFill()
                .brightness(pulse - 1.0)
                .saturation(pulse)
        }
        .clipped()
    }
}
