import AppKit
import SwiftUI
import CoreGraphics

extension KeyCombo {
    /// Build a KeyCombo from an NSEvent key press, translating modifier flags to CGEventFlags.
    static func from(event: NSEvent) -> KeyCombo {
        var cg: UInt64 = 0
        let m = event.modifierFlags
        if m.contains(.command) { cg |= CGEventFlags.maskCommand.rawValue }
        if m.contains(.shift)   { cg |= CGEventFlags.maskShift.rawValue }
        if m.contains(.option)  { cg |= CGEventFlags.maskAlternate.rawValue }
        if m.contains(.control) { cg |= CGEventFlags.maskControl.rawValue }

        var display = ""
        if m.contains(.control) { display += "⌃" }
        if m.contains(.option)  { display += "⌥" }
        if m.contains(.shift)   { display += "⇧" }
        if m.contains(.command) { display += "⌘" }
        let key = (event.charactersIgnoringModifiers ?? "").uppercased()
        display += key.isEmpty ? "key\(event.keyCode)" : key

        return KeyCombo(keyCode: event.keyCode, modifiers: cg, display: display)
    }
}

/// An NSView that grabs focus and reports the next key combo pressed.
struct KeyCaptureView: NSViewRepresentable {
    var onCapture: (KeyCombo) -> Void

    func makeNSView(context: Context) -> CaptureNSView {
        let v = CaptureNSView()
        v.onCapture = onCapture
        return v
    }
    func updateNSView(_ nsView: CaptureNSView, context: Context) {
        nsView.onCapture = onCapture
    }

    final class CaptureNSView: NSView {
        var onCapture: ((KeyCombo) -> Void)?
        override var acceptsFirstResponder: Bool { true }
        override func viewDidMoveToWindow() { window?.makeFirstResponder(self) }
        override func keyDown(with event: NSEvent) {
            onCapture?(KeyCombo.from(event: event))
        }
        override func draw(_ dirtyRect: NSRect) {
            NSColor.controlAccentColor.withAlphaComponent(0.12).setFill()
            dirtyRect.fill()
        }
    }
}
