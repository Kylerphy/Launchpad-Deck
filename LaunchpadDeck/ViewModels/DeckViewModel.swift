import Foundation
import Combine

/// Central app state: MIDI device status, profiles, active page, and pad dispatch.
@MainActor
final class DeckViewModel: ObservableObject {

    @Published var devices: [LaunchpadDevice] = []
    @Published var profiles: [Profile] = []
    @Published var activeProfileID: UUID? { didSet { activePageIndex = 0; renderLEDs() } }
    @Published var activePageIndex: Int = 0 { didSet { renderLEDs() } }
    @Published var selectedPad: Int?          // pad currently being edited
    @Published var lastPressed: Int?          // for transient UI highlight

    private let midi = MIDIManager()
    private let store = ProfileStore.shared
    private var didBootstrap = false

    var hasAccessibility: Bool { Permissions.hasAccessibility }
    func requestAccessibility() { Permissions.requestAccessibility() }

    var isConnected: Bool { devices.contains { $0.connected } }
    var statusText: String {
        if let d = devices.first(where: { $0.connected }) { return "Connected — \(d.displayName)" }
        return "No Launchpad detected"
    }

    var activeProfile: Profile? {
        get { profiles.first { $0.id == activeProfileID } }
    }
    var activePage: Page? {
        guard let p = activeProfile, activePageIndex < p.pages.count else { return nil }
        return p.pages[activePageIndex]
    }

    func bootstrap() {
        guard !didBootstrap else { return }
        didBootstrap = true
        profiles = store.loadAll()
        if profiles.isEmpty {
            let def = Profile.makeDefault()
            store.save(def)
            profiles = [def]
        }
        activeProfileID = profiles.first?.id

        midi.onDevicesChanged = { [weak self] devs in
            Task { @MainActor in
                self?.devices = devs
                self?.renderLEDs()
            }
        }
        midi.onPadPressed = { [weak self] index in
            Task { @MainActor in self?.handlePress(index) }
        }
        midi.onSceneButton = { [weak self] row in
            Task { @MainActor in self?.handleScene(row) }
        }
        midi.start()
    }

    // MARK: - LED feedback

    private func color(for index: Int) -> LEDColor {
        let b = binding(at: index)
        if let c = b.color { return c }
        return b.action == .none ? .off : .green   // auto-light assigned pads
    }

    func renderLEDs() {
        guard isConnected else { return }
        for i in 0..<64 { midi.setLED(i, color: color(for: i)) }
        // Page indicator on the right-column scene buttons.
        for r in 0..<8 {
            let c: LEDColor
            if r == activePageIndex { c = .green }                 // active page
            else if r < pageCount { c = .blue }                    // available page (blue)
            else { c = .off }                                      // no page
            midi.setSceneLED(r, color: c)
        }
    }

    private func handleScene(_ row: Int) {
        guard row < pageCount else { return }   // no page there → ignore
        activePageIndex = row                    // didSet re-renders LEDs
    }

    // MARK: - Dispatch

    private func handlePress(_ index: Int) {
        lastPressed = index
        Task {
            try? await Task.sleep(nanoseconds: 200_000_000)
            await MainActor.run { if self.lastPressed == index { self.lastPressed = nil } }
        }

        let action = activePage?.binding(at: index).action ?? .none
        if action == .none {
            blinkUnassigned(index)          // empty pad → red blink for 1.5s
        } else {
            ActionExecutor.execute(action)
            flashAssigned(index)            // assigned pad → white flash
        }
    }

    private func flashAssigned(_ index: Int) {
        midi.setLED(index, color: .white)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 200_000_000)
            midi.setLED(index, color: color(for: index))
        }
    }

    private func blinkUnassigned(_ index: Int) {
        Task { @MainActor in
            for _ in 0..<3 {                // 3 × (0.25 on + 0.25 off) = 1.5s
                midi.setLED(index, color: .red)
                try? await Task.sleep(nanoseconds: 250_000_000)
                midi.setLED(index, color: .off)
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
            midi.setLED(index, color: color(for: index))
        }
    }

    // MARK: - Editing

    func binding(at index: Int) -> PadBinding {
        activePage?.binding(at: index) ?? PadBinding(id: index)
    }

    func updateBinding(_ binding: PadBinding) {
        guard let pid = activeProfileID,
              let pIdx = profiles.firstIndex(where: { $0.id == pid }),
              activePageIndex < profiles[pIdx].pages.count else { return }
        var pads = profiles[pIdx].pages[activePageIndex].pads
        if let i = pads.firstIndex(where: { $0.id == binding.id }) {
            pads[i] = binding
        } else {
            pads.append(binding)
        }
        profiles[pIdx].pages[activePageIndex].pads = pads
        store.save(profiles[pIdx])
        renderLEDs()
    }

    // MARK: - Profiles & pages

    func addProfile(named name: String) {
        let p = Profile(name: name)
        store.save(p)
        profiles.append(p)
        activeProfileID = p.id
        activePageIndex = 0
    }

    func addPage() {
        guard let pid = activeProfileID,
              let pIdx = profiles.firstIndex(where: { $0.id == pid }) else { return }
        let n = profiles[pIdx].pages.count + 1
        profiles[pIdx].pages.append(Page(name: "Page \(n)"))
        store.save(profiles[pIdx])
        activePageIndex = profiles[pIdx].pages.count - 1
    }

    var pageCount: Int { activeProfile?.pages.count ?? 0 }
}
