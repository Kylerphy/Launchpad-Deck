import OSLog

enum Log {
    static let midi = Logger(subsystem: "com.kylerphy.LaunchpadDeck", category: "MIDI")
    static let action = Logger(subsystem: "com.kylerphy.LaunchpadDeck", category: "Action")
    static let store = Logger(subsystem: "com.kylerphy.LaunchpadDeck", category: "Store")
}
