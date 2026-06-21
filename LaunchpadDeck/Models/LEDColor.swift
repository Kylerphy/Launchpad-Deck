import SwiftUI
import AppKit

/// A fully customizable LED color stored as RGB (each component 0...1).
/// MK2 renders true RGB via SysEx; classic models approximate with red/green.
struct LEDColor: Codable, Equatable {
    var r: Double            // 0...1
    var g: Double            // 0...1
    var b: Double            // 0...1
    var on: Bool

    init(r: Double = 0, g: Double = 1, b: Double = 0, on: Bool = true) {
        self.r = r; self.g = g; self.b = b; self.on = on
    }

    /// Convenience initializer from 0...255 integer components.
    init(r255: Int, g255: Int, b255: Int, on: Bool = true) {
        self.init(r: Double(r255) / 255, g: Double(g255) / 255, b: Double(b255) / 255, on: on)
    }

    static let off   = LEDColor(r: 0, g: 0, b: 0, on: false)
    static let white = LEDColor(r: 1, g: 1, b: 1, on: true)
    static let red   = LEDColor(r: 1, g: 0, b: 0, on: true)
    static let green = LEDColor(r: 0, g: 1, b: 0, on: true)
    static let blue  = LEDColor(r: 0, g: 0.45, b: 1, on: true)

    /// On-screen swatch color.
    var swatch: Color {
        on ? Color(red: r, green: g, blue: b) : Color.white.opacity(0.10)
    }

    /// RGB components in 0...1 (off → black).
    func rgb() -> (r: Double, g: Double, b: Double) {
        on ? (r, g, b) : (0, 0, 0)
    }

    // MARK: Codable (with migration from the old hue/saturation format)

    enum CodingKeys: String, CodingKey { case r, g, b, on, hue, saturation }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        on = (try? c.decode(Bool.self, forKey: .on)) ?? true
        if let rr = try? c.decode(Double.self, forKey: .r),
           let gg = try? c.decode(Double.self, forKey: .g),
           let bb = try? c.decode(Double.self, forKey: .b) {
            r = rr; g = gg; b = bb
        } else if let hue = try? c.decode(Double.self, forKey: .hue) {
            // Legacy profiles stored hue (0–360) + saturation.
            let sat = (try? c.decode(Double.self, forKey: .saturation)) ?? 1
            let ns = NSColor(calibratedHue: hue / 360, saturation: sat, brightness: 1, alpha: 1)
                .usingColorSpace(.sRGB)
            r = Double(ns?.redComponent ?? 0)
            g = Double(ns?.greenComponent ?? 1)
            b = Double(ns?.blueComponent ?? 0)
        } else {
            r = 0; g = 1; b = 0
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(r, forKey: .r)
        try c.encode(g, forKey: .g)
        try c.encode(b, forKey: .b)
        try c.encode(on, forKey: .on)
    }
}
