import SwiftUI
import AppKit

/// Inspector for the selected pad, laid out to match the design.
/// Explicit model: edit the fields, then press **Save** to apply + persist, or
/// **Clear** (red) to empty the pad. When no pad is selected the same panel is
/// shown disabled with placeholder text, so the layout never shifts.
struct PadEditorView: View {
    @EnvironmentObject var deck: DeckViewModel
    let index: Int?

    private enum Kind: String, CaseIterable, Identifiable {
        case none = "Empty"
        case keyboard = "Keyboard Shortcut"
        case openApp = "Open App"
        case openURL = "Open Url"
        case openFile = "Open File/Folder"
        case shell = "Run Shell Command"
        case appleScript = "AppleScript"
        case system = "System Action"
        var id: String { rawValue }
    }

    @State private var kind: Kind = .openURL
    @State private var label = ""
    @State private var combo: KeyCombo?
    @State private var text = ""
    @State private var systemType: SystemActionType = .playPause
    @State private var r: Double = 128
    @State private var g: Double = 26
    @State private var b: Double = 128
    @State private var hue: Double = 300
    @State private var capturing = false
    @State private var isLoading = false
    @FocusState private var boxFocused: Bool

    private var isActive: Bool { index != nil }

    var body: some View {
        GlassPanel {
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Pad number \"\(index.map { String($0 + 1) } ?? "")\"")
                            .font(.helv(30, .bold))

                        VStack(alignment: .leading, spacing: 4) {
                            fieldLabel("Name")
                            TextField("Placeholder", text: $label)
                                .textFieldStyle(.plain)
                                .font(.helv(18, .bold))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            fieldLabel("Action")
                            DropdownMenu(title: kind.rawValue, font: .helv(18, .bold)) {
                                ForEach(Kind.allCases) { k in Button(k.rawValue) { kind = k } }
                            }
                        }

                        content

                        VStack(alignment: .leading, spacing: 16) {
                            Text("Select pad color").font(.helv(16, .bold))
                            HStack(alignment: .center, spacing: 16) {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(red: r / 255, green: g / 255, blue: b / 255))
                                    .frame(width: 52, height: 52)
                                VStack(alignment: .leading, spacing: 12) {
                                    Slider(value: $hue, in: 0...360)
                                        .onChange(of: hue) { hueChanged() }
                                    HStack(spacing: 12) {
                                        Text("RGB value").font(.helv(14, .bold)).foregroundStyle(.white.opacity(0.8))
                                        rgbField("R", $r)
                                        rgbField("G", $g)
                                        rgbField("B", $b)
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 30)
                    .padding(.top, 30)
                    .padding(.bottom, 16)
                    .disabled(!isActive)
                    .opacity(isActive ? 1 : 0.55)
                }

                HStack(spacing: 12) {
                    Spacer()
                    actionButton("Clear", tint: .red) { clear() }
                    actionButton("Save", tint: Palette.accent) { save() }
                }
                .padding(.horizontal, 30)
                .padding(.vertical, 18)
                .disabled(!isActive)
                .opacity(isActive ? 1 : 0.4)
            }
            .foregroundStyle(.white)
        }
        .onAppear(perform: load)
        .onChange(of: index) { load() }
    }

    // MARK: - Action editors

    @ViewBuilder private var content: some View {
        switch kind {
        case .none:
            Text("This pad does nothing.").font(.helv(13)).foregroundStyle(.white.opacity(0.5))
        case .keyboard:
            VStack(alignment: .leading, spacing: 10) {
                Text(combo?.display ?? "Not set").font(.helv(20, .bold)).monospaced()
                if capturing {
                    KeyCaptureView { c in combo = c; capturing = false }
                        .frame(height: 44).clipShape(RoundedRectangle(cornerRadius: 8))
                    Text("Press a key combination…").font(.helv(12)).foregroundStyle(.white.opacity(0.5))
                } else {
                    pillButton("Record Shortcut") { capturing = true }
                }
            }
        case .openApp:
            bigBox(placeholder: "/Applications/App.app")
            pillButton("Choose…") { pickFile(appsOnly: true) }
        case .openURL:
            bigBox(placeholder: "Insert url....")
        case .openFile:
            bigBox(placeholder: "Path to file or folder")
            pillButton("Choose…") { pickFile(appsOnly: false) }
        case .shell:
            bigBox(placeholder: "echo hello")
        case .appleScript:
            bigBox(placeholder: "tell application \"Finder\" to …")
        case .system:
            DropdownMenu(title: systemType.label, font: .helv(18, .bold)) {
                ForEach(SystemActionType.allCases) { t in Button(t.label) { systemType = t } }
            }
        }
    }

    /// Big input box. The text field fills the whole box and a tap anywhere inside
    /// focuses it — so you can never click a "dead" area.
    private func bigBox(placeholder: String) -> some View {
        ZStack(alignment: .topLeading) {
            TextField("", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.helv(14))
                .foregroundStyle(.white)
                .focused($boxFocused)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(14)
            if text.isEmpty {
                Text(placeholder).font(.helv(13)).italic()
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(14)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .allowsHitTesting(false)
            }
        }
        .frame(height: 130)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.black.opacity(0.30))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Palette.fieldStroke))
        )
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onTapGesture { boxFocused = true }
    }

    // MARK: - Color helpers

    private func rgbField(_ name: String, _ value: Binding<Double>) -> some View {
        HStack(spacing: 3) {
            Text("\(name):").font(.helv(13)).foregroundStyle(.white.opacity(0.7))
            TextField("", value: Binding(
                get: { Int(value.wrappedValue) },
                set: { value.wrappedValue = Double(min(255, max(0, $0))) }
            ), format: .number)
                .textFieldStyle(.plain)
                .font(.helv(13))
                .italic()
                .foregroundStyle(.white)
                .frame(width: 26)
                .multilineTextAlignment(.leading)
        }
    }

    private func hueChanged() {
        guard !isLoading else { return }
        let c = NSColor(calibratedHue: hue / 360, saturation: 1, brightness: 1, alpha: 1)
            .usingColorSpace(.sRGB)
        r = Double((c?.redComponent ?? 1) * 255)
        g = Double((c?.greenComponent ?? 0) * 255)
        b = Double((c?.blueComponent ?? 0) * 255)
    }

    // MARK: - Small UI helpers

    private func fieldLabel(_ s: String) -> some View {
        Text(s).font(.helv(13)).foregroundStyle(.white.opacity(0.55))
    }

    private func pillButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.helv(13, .medium))
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(Capsule().fill(Color.white.opacity(0.08)))
                .overlay(Capsule().strokeBorder(Palette.fieldStroke))
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
    }

    private func actionButton(_ title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.helv(15, .bold))
                .frame(minWidth: 76)
                .padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(tint))
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
    }

    // MARK: - Load / Save / Clear

    private func load() {
        isLoading = true
        capturing = false
        boxFocused = false
        guard let idx = index else {
            kind = .openURL; label = ""; text = ""; combo = nil
            r = 128; g = 26; b = 128; hue = 300
            DispatchQueue.main.async { isLoading = false }
            return
        }
        let bnd = deck.binding(at: idx)
        label = bnd.label
        if let c = bnd.color, c.on {
            r = c.r * 255; g = c.g * 255; b = c.b * 255
        } else {
            r = 0; g = 255; b = 0
        }
        hue = Double(NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1).hueComponent) * 360
        text = ""
        switch bnd.action {
        case .none: kind = .none; combo = nil
        case .keyboardShortcut(let c): kind = .keyboard; combo = c
        case .openApp(let p): kind = .openApp; text = p
        case .openURL(let u): kind = .openURL; text = u
        case .openPath(let p): kind = .openFile; text = p
        case .shell(let c): kind = .shell; text = c
        case .appleScript(let s): kind = .appleScript; text = s
        case .system(let t): kind = .system; systemType = t
        case .sequence: kind = .none
        }
        DispatchQueue.main.async { isLoading = false }
    }

    private func currentAction() -> PadAction {
        switch kind {
        case .none: return .none
        case .keyboard: return combo.map { .keyboardShortcut($0) } ?? .none
        case .openApp: return text.isEmpty ? .none : .openApp(path: text)
        case .openURL: return text.isEmpty ? .none : .openURL(url: text)
        case .openFile: return text.isEmpty ? .none : .openPath(path: text)
        case .shell: return text.isEmpty ? .none : .shell(command: text)
        case .appleScript: return text.isEmpty ? .none : .appleScript(source: text)
        case .system: return .system(systemType)
        }
    }

    private func save() {
        guard let idx = index else { return }
        var bnd = deck.binding(at: idx)
        bnd.action = currentAction()
        bnd.label = label
        bnd.color = LEDColor(r255: Int(r), g255: Int(g), b255: Int(b), on: true)  // chosen color is always lit
        deck.updateBinding(bnd)
    }

    private func clear() {
        guard let idx = index else { return }
        var bnd = deck.binding(at: idx)
        bnd.action = .none
        bnd.label = ""
        bnd.color = nil
        deck.updateBinding(bnd)
        load()
    }

    private func pickFile(appsOnly: Bool) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = !appsOnly
        if appsOnly { panel.allowedContentTypes = [.application] }
        if panel.runModal() == .OK, let url = panel.url { text = url.path }
    }
}
