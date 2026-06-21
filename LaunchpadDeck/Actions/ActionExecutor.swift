import AppKit
import CoreGraphics

/// Executes a PadAction. Phase 1 implements keyboard shortcuts;
/// other cases are routed here and filled in during later phases.
enum ActionExecutor {

    static func execute(_ action: PadAction) {
        switch action {
        case .none:
            break
        case .keyboardShortcut(let combo):
            guard ensureTrusted() else { return }
            postKeyCombo(combo)
        case .openApp(let path):
            openApp(path)
        case .openURL(let url):
            if let u = URL(string: url) { NSWorkspace.shared.open(u) }
        case .openPath(let path):
            NSWorkspace.shared.open(URL(fileURLWithPath: (path as NSString).expandingTildeInPath))
        case .shell(let command):
            runShell(command)
        case .appleScript(let source):
            runAppleScript(source)
        case .system(let type):
            if type.needsAccessibility && !ensureTrusted() { return }
            SystemActions.perform(type)
        case .sequence(let steps):
            runSequence(steps)
        }
    }

    // MARK: - Shell / AppleScript / Sequence

    private static func runShell(_ command: String) {
        DispatchQueue.global(qos: .userInitiated).async {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/bin/zsh")
            p.arguments = ["-lc", command]
            do { try p.run() } catch { Log.action.error("Shell failed: \(error.localizedDescription)") }
        }
    }

    private static func runAppleScript(_ source: String) {
        DispatchQueue.main.async {
            var err: NSDictionary?
            NSAppleScript(source: source)?.executeAndReturnError(&err)
            if let err { Log.action.error("AppleScript error: \(err)") }
        }
    }

    private static func runSequence(_ steps: [SequenceStep]) {
        Task.detached {
            for step in steps {
                await MainActor.run { execute(step.action) }
                if step.delay > 0 {
                    try? await Task.sleep(nanoseconds: UInt64(step.delay * 1_000_000_000))
                }
            }
        }
    }

    /// Returns true if Accessibility is granted; otherwise shows the system prompt and returns false.
    @discardableResult
    private static func ensureTrusted() -> Bool {
        if Permissions.hasAccessibility { return true }
        Permissions.requestAccessibility()
        Log.action.info("Accessibility not granted — prompting user")
        return false
    }

    // MARK: - Keyboard

    /// Posts a synthetic key down/up with modifier flags. Requires Accessibility permission.
    static func postKeyCombo(_ combo: KeyCombo) {
        let src = CGEventSource(stateID: .combinedSessionState)
        let flags = CGEventFlags(rawValue: combo.modifiers)
        if let down = CGEvent(keyboardEventSource: src, virtualKey: combo.keyCode, keyDown: true) {
            down.flags = flags
            down.post(tap: .cghidEventTap)
        }
        if let up = CGEvent(keyboardEventSource: src, virtualKey: combo.keyCode, keyDown: false) {
            up.flags = flags
            up.post(tap: .cghidEventTap)
        }
    }

    private static func openApp(_ path: String) {
        let url = URL(fileURLWithPath: path)
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }
}
