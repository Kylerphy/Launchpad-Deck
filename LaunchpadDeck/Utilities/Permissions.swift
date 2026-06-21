import ApplicationServices

enum Permissions {
    /// True if the app may post synthetic keyboard events.
    static var hasAccessibility: Bool { AXIsProcessTrusted() }

    /// Prompt the user to grant Accessibility (shows the system dialog once).
    @discardableResult
    static func requestAccessibility() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }
}
