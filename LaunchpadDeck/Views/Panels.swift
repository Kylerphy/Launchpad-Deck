import SwiftUI

// MARK: - Reusable dropdown (value + trailing chevron, no system indicator)

struct DropdownMenu<Content: View>: View {
    let title: String
    var font: Font = .helv(15)
    @ViewBuilder var content: () -> Content

    var body: some View {
        Menu {
            content()
        } label: {
            HStack(spacing: 5) {
                Text(title).font(font).lineLimit(1)
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(.white)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}

// MARK: - Status panel (top-right)

struct StatusPanel: View {
    @EnvironmentObject var deck: DeckViewModel

    var body: some View {
        GlassPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Text("Launchpad status:").font(.helv(15, .bold)).lineLimit(1)
                    Text(deck.isConnected ? "Connected" : "Not connected").font(.helv(15)).lineLimit(1)
                    Spacer(minLength: 6)
                    Circle()
                        .fill(deck.isConnected ? Color.green : Color.red)
                        .frame(width: 11, height: 11)
                }

                HStack(spacing: 6) {
                    Text("Profile selected:").font(.helv(15, .bold)).lineLimit(1)
                    DropdownMenu(title: deck.activeProfile?.name ?? "—") {
                        ForEach(deck.profiles) { p in
                            Button(p.name) { deck.activeProfileID = p.id }
                        }
                        Divider()
                        Button("＋ New profile") { deck.addProfile(named: "New Profile") }
                    }
                }

                HStack(spacing: 6) {
                    Text("Page number:").font(.helv(15, .bold)).lineLimit(1)
                    DropdownMenu(title: "\(deck.activePageIndex + 1)") {
                        ForEach(0..<max(deck.pageCount, 1), id: \.self) { i in
                            Button("\(i + 1)") { deck.activePageIndex = i }
                        }
                        Divider()
                        Button("＋ New page") { deck.addPage() }
                    }
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 22)
            .padding(.vertical, 22)
        }
    }
}
