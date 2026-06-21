import Cocoa

/// System-level actions: media keys, volume, brightness, display sleep.
enum SystemActions {

    // NX special key codes (IOKit/hidsystem/ev_keymap.h).
    private static let SOUND_UP: Int32 = 0
    private static let SOUND_DOWN: Int32 = 1
    private static let BRIGHTNESS_UP: Int32 = 2
    private static let BRIGHTNESS_DOWN: Int32 = 3
    private static let MUTE: Int32 = 7
    private static let PLAY: Int32 = 16
    private static let NEXT: Int32 = 19
    private static let PREV: Int32 = 20

    static func perform(_ type: SystemActionType) {
        switch type {
        // No-permission path (Standard Additions / pmset).
        case .volumeUp: runScript("set volume output volume (output volume of (get volume settings) + 10)")
        case .volumeDown: runScript("set volume output volume (output volume of (get volume settings) - 10)")
        case .mute: runScript("set volume output muted (not (output muted of (get volume settings)))")
        case .sleepDisplay: sleepDisplay()
        // Accessibility-required path (synthetic media/brightness keys).
        case .playPause: tap(PLAY)
        case .nextTrack: tap(NEXT)
        case .previousTrack: tap(PREV)
        case .brightnessUp: tap(BRIGHTNESS_UP)
        case .brightnessDown: tap(BRIGHTNESS_DOWN)
        }
    }

    private static func runScript(_ source: String) {
        DispatchQueue.main.async {
            var err: NSDictionary?
            NSAppleScript(source: source)?.executeAndReturnError(&err)
            if let err { Log.action.error("SystemAction script error: \(err)") }
        }
    }

    private static func tap(_ key: Int32) {
        postAux(key, down: true)
        postAux(key, down: false)
    }

    /// Post a system-defined (NX) auxiliary key event.
    private static func postAux(_ key: Int32, down: Bool) {
        let flags: NSEvent.ModifierFlags = down ? NSEvent.ModifierFlags(rawValue: 0xA00)
                                                 : NSEvent.ModifierFlags(rawValue: 0xB00)
        let data1 = Int((key << 16) | ((down ? 0xA : 0xB) << 8))
        let event = NSEvent.otherEvent(with: .systemDefined,
                                       location: .zero,
                                       modifierFlags: flags,
                                       timestamp: 0,
                                       windowNumber: 0,
                                       context: nil,
                                       subtype: 8,
                                       data1: data1,
                                       data2: -1)
        event?.cgEvent?.post(tap: .cghidEventTap)
    }

    private static func sleepDisplay() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        p.arguments = ["displaysleepnow"]
        try? p.run()
    }
}
