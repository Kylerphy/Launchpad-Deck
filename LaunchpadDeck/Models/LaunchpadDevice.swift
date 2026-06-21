import Foundation

/// Known Launchpad families. Determines MIDI note <-> grid mapping & LED protocol.
enum LaunchpadModel: String, Codable {
    case classic   // Launchpad MK1, Launchpad S, Launchpad Mini (classic)
    case mk2       // Launchpad MK2
    case unknown

    static func detect(from name: String) -> LaunchpadModel {
        let n = name.lowercased()
        guard n.contains("launchpad") else { return .unknown }
        if n.contains("mk2") || n.contains("mkii") { return .mk2 }
        return .classic
    }
}

/// Represents a detected Launchpad with its CoreMIDI endpoints.
struct LaunchpadDevice: Identifiable, Equatable {
    let id: String          // unique endpoint name
    let displayName: String
    let model: LaunchpadModel
    var connected: Bool
}
