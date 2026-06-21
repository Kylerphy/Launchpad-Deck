import SwiftUI
import AppKit

@main
struct LaunchpadDeckApp: App {
    @StateObject private var deck = DeckViewModel()

    var body: some Scene {
        Window("LaunchpadDeck", id: "main") {
            MainView()
                .environmentObject(deck)
                .frame(minWidth: 880, minHeight: 495)
                .onAppear { deck.bootstrap() }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1200, height: 675)

        MenuBarExtra("LaunchpadDeck", systemImage: "square.grid.3x3.fill") {
            MenuBarContent().environmentObject(deck)
        }
    }
}

/// The dropdown shown from the status-bar icon.
struct MenuBarContent: View {
    @EnvironmentObject var deck: DeckViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(deck.statusText)
        Divider()
        Button("Apri LaunchpadDeck") {
            deck.bootstrap()
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        if !deck.hasAccessibility {
            Button("Concedi Accessibilità…") { deck.requestAccessibility() }
        }
        Divider()
        Button("Esci") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }
}
