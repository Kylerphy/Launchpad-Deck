import Foundation

/// A single pad binding. Color is reserved for Phase 2 LED feedback.
struct PadBinding: Codable, Equatable, Identifiable {
    var id: Int            // 0..63, row-major index (row*8 + col)
    var action: PadAction
    var label: String
    var color: LEDColor?   // LED color; nil = auto

    init(id: Int, action: PadAction = .none, label: String = "", color: LEDColor? = nil) {
        self.id = id
        self.action = action
        self.label = label
        self.color = color
    }

    enum CodingKeys: String, CodingKey { case id, action, label, color }

    // Lenient decode: tolerate older profiles where `color` had a different shape.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        action = (try? c.decode(PadAction.self, forKey: .action)) ?? .none
        label = (try? c.decode(String.self, forKey: .label)) ?? ""
        color = try? c.decode(LEDColor.self, forKey: .color)
    }
}

/// A page holds the 64 pad bindings of the 8x8 grid.
struct Page: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var pads: [PadBinding]

    init(id: UUID = UUID(), name: String, pads: [PadBinding]? = nil) {
        self.id = id
        self.name = name
        self.pads = pads ?? (0..<64).map { PadBinding(id: $0) }
    }

    func binding(at index: Int) -> PadBinding {
        pads.first { $0.id == index } ?? PadBinding(id: index)
    }
}

/// A profile is a named collection of pages. Optionally bound to an app bundle id.
struct Profile: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var pages: [Page]
    var appBundleID: String?   // Phase 3+: per-app activation

    init(id: UUID = UUID(), name: String, pages: [Page]? = nil, appBundleID: String? = nil) {
        self.id = id
        self.name = name
        self.pages = pages ?? [Page(name: "Page 1")]
        self.appBundleID = appBundleID
    }

    static func makeDefault() -> Profile {
        Profile(name: "Default")
    }
}
