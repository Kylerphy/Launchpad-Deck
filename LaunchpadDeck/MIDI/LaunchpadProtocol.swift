import Foundation

/// Translates between the 8x8 grid index (0..63, row-major, row 0 = top)
/// and the MIDI note/CC numbers used by each Launchpad family.
/// Also builds LED messages (used from Phase 2 onward).
enum LaunchpadProtocol {

    /// Convert an incoming MIDI note to a grid index (0..63), or nil if outside the 8x8 pad area.
    static func gridIndex(forNote note: UInt8, model: LaunchpadModel) -> Int? {
        switch model {
        case .classic:
            // Classic layout: note = row*16 + col. Pads use col 0..7; col 8 is the right-side column.
            let row = Int(note) / 16
            let col = Int(note) % 16
            guard (0...7).contains(row), (0...7).contains(col) else { return nil }
            return row * 8 + col
        case .mk2:
            // MK2 layout: note = (8 - row)*10 + (col + 1). Pads 11..88, last digit 1..8.
            let r = Int(note) / 10
            let c = Int(note) % 10
            guard (1...8).contains(r), (1...8).contains(c) else { return nil }
            let row = 8 - r
            let col = c - 1
            return row * 8 + col
        case .unknown:
            return nil
        }
    }

    /// Convert a grid index (0..63) back to the MIDI note for the model.
    static func note(forGridIndex index: Int, model: LaunchpadModel) -> UInt8? {
        guard (0..<64).contains(index) else { return nil }
        let row = index / 8
        let col = index % 8
        switch model {
        case .classic:
            return UInt8(row * 16 + col)
        case .mk2:
            return UInt8((8 - row) * 10 + (col + 1))
        case .unknown:
            return nil
        }
    }

    /// Right-column "scene" buttons → row 0..7 (top to bottom). Used to select pages.
    static func sceneRow(forNote note: UInt8, model: LaunchpadModel) -> Int? {
        switch model {
        case .classic:
            guard Int(note) % 16 == 8 else { return nil }
            let row = Int(note) / 16
            return (0...7).contains(row) ? row : nil
        case .mk2:
            guard Int(note) % 10 == 9 else { return nil }
            let r = Int(note) / 10
            guard (1...8).contains(r) else { return nil }
            return 8 - r
        case .unknown:
            return nil
        }
    }

    static func sceneNote(forRow row: Int, model: LaunchpadModel) -> UInt8? {
        guard (0...7).contains(row) else { return nil }
        switch model {
        case .classic: return UInt8(row * 16 + 8)
        case .mk2: return UInt8((8 - row) * 10 + 9)
        case .unknown: return nil
        }
    }

    /// Build the MIDI message(s) lighting a pad (by grid index) with the given color.
    static func ledMessages(gridIndex: Int, color: LEDColor, model: LaunchpadModel) -> [[UInt8]] {
        guard let n = note(forGridIndex: gridIndex, model: model) else { return [] }
        return ledMessages(note: n, color: color, model: model)
    }

    /// Build the MIDI message(s) lighting any pad/button by its raw note number.
    /// MK2 uses an RGB SysEx; classic encodes red/green into the Note On velocity.
    static func ledMessages(note n: UInt8, color: LEDColor, model: LaunchpadModel) -> [[UInt8]] {
        switch model {
        case .mk2:
            guard color.on else { return [[0x90, n, 0]] }
            let (r, g, b) = color.rgb()
            let rr = UInt8((r * 63).rounded())
            let gg = UInt8((g * 63).rounded())
            let bb = UInt8((b * 63).rounded())
            // F0 00 20 29 02 18 0B <pad> <r> <g> <b> F7
            return [[0xF0, 0x00, 0x20, 0x29, 0x02, 0x18, 0x0B, n, rr, gg, bb, 0xF7]]
        case .classic:
            return [[0x90, n, classicVelocity(color)]]
        case .unknown:
            return []
        }
    }

    /// Classic velocity: green*16 + red + 12 (display flags). 2-bit per channel.
    private static func classicVelocity(_ color: LEDColor) -> UInt8 {
        guard color.on else { return 12 }
        let (r, g, _) = color.rgb()
        let red = UInt8((r * 3).rounded())
        let green = UInt8((g * 3).rounded())
        return green * 16 + red + 12
    }

    /// Turn every pad off (full reset). Classic supports controller 0x00 reset.
    static func resetMessage(model: LaunchpadModel) -> [UInt8] {
        [0xB0, 0x00, 0x00]
    }
}
