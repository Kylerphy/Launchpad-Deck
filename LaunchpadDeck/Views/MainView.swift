import SwiftUI

struct MainView: View {
    @EnvironmentObject var deck: DeckViewModel

    // Fixed design canvas (the artwork's native 16:9). The whole UI is laid out at
    // this size and scaled to fit the window — so the composition always matches the
    // design exactly and resizing can never reflow or overlap anything.
    private let refW: CGFloat = 1200
    private let refH: CGFloat = 675

    var body: some View {
        ZStack {
            LavaBackground().ignoresSafeArea()          // fills the window (covers any letterbox)
            GeometryReader { geo in
                let s = min(geo.size.width / refW, geo.size.height / refH)
                canvas
                    .frame(width: refW, height: refH)
                    .scaleEffect(s)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }

    /// Everything positioned at design coordinates within the 1200×675 canvas.
    private var canvas: some View {
        ZStack(alignment: .topLeading) {
            LavaBackground()
                .frame(width: refW, height: refH)
                .clipped()

            GridView()
                .frame(width: 503, height: 503)
                .offset(x: 134, y: 89)

            GlassEffectContainer(spacing: 14) {
                VStack(spacing: 31) {
                    StatusPanel()
                    PadEditorView(index: deck.selectedPad)
                        .frame(height: 444)
                }
            }
            .frame(width: 338)
            .offset(x: 838, y: 56)
        }
        .frame(width: refW, height: refH)
    }
}
