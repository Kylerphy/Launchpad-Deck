import Foundation

/// A key combination expressed via virtual key code + modifier flags (CGEventFlags raw).
struct KeyCombo: Codable, Equatable, Hashable {
    var keyCode: UInt16
    var modifiers: UInt64   // subset of CGEventFlags.rawValue
    var display: String     // human readable, e.g. "⌘⇧A"
}

/// System-level actions handled internally (no user payload).
enum SystemActionType: String, Codable, CaseIterable, Identifiable {
    case volumeUp, volumeDown, mute
    case playPause, nextTrack, previousTrack
    case brightnessUp, brightnessDown
    case sleepDisplay
    var id: String { rawValue }

    /// Volume/mute/sleep are done via AppleScript/pmset and need no permission;
    /// media keys and brightness post synthetic events that require Accessibility.
    var needsAccessibility: Bool {
        switch self {
        case .volumeUp, .volumeDown, .mute, .sleepDisplay: return false
        case .playPause, .nextTrack, .previousTrack, .brightnessUp, .brightnessDown: return true
        }
    }

    var label: String {
        switch self {
        case .volumeUp: return "Volume +"
        case .volumeDown: return "Volume −"
        case .mute: return "Mute"
        case .playPause: return "Play/Pause"
        case .nextTrack: return "Next Track"
        case .previousTrack: return "Previous Track"
        case .brightnessUp: return "Brightness +"
        case .brightnessDown: return "Brightness −"
        case .sleepDisplay: return "Sleep Display"
        }
    }
}

/// One step of an automation sequence.
struct SequenceStep: Codable, Equatable {
    var action: PadAction
    var delay: Double   // seconds to wait AFTER executing this step
}

/// All supported pad actions. Codable enum with associated values.
/// New action kinds (OBS, Spotify, MQTT, HTTP…) are added as new cases.
indirect enum PadAction: Codable, Equatable {
    case none
    case keyboardShortcut(KeyCombo)
    case openApp(path: String)
    case shell(command: String)
    case openURL(url: String)
    case openPath(path: String)
    case appleScript(source: String)
    case system(SystemActionType)
    case sequence([SequenceStep])

    var summary: String {
        switch self {
        case .none: return "Empty"
        case .keyboardShortcut(let k): return "Key: \(k.display)"
        case .openApp(let p): return "App: \((p as NSString).lastPathComponent)"
        case .shell(let c): return "Shell: \(c)"
        case .openURL(let u): return "URL: \(u)"
        case .openPath(let p): return "Open: \((p as NSString).lastPathComponent)"
        case .appleScript: return "AppleScript"
        case .system(let s): return s.label
        case .sequence(let s): return "Sequence (\(s.count))"
        }
    }
}
