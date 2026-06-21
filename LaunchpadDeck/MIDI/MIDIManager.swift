import Foundation
import CoreMIDI

/// Owns the CoreMIDI client, scans for Launchpad endpoints, supports hot-plug,
/// parses incoming pad presses and sends LED messages.
final class MIDIManager {

    /// Called on the main queue when the device list changes.
    var onDevicesChanged: (([LaunchpadDevice]) -> Void)?
    /// Called on the main queue when a pad is pressed (grid index 0..63).
    var onPadPressed: ((Int) -> Void)?
    /// Called on the main queue when a right-column scene button is pressed (row 0..7).
    var onSceneButton: ((Int) -> Void)?

    private(set) var devices: [LaunchpadDevice] = []
    private(set) var activeModel: LaunchpadModel = .unknown

    private var client = MIDIClientRef()
    private var inPort = MIDIPortRef()
    private var outPort = MIDIPortRef()
    private var connectedSource: MIDIEndpointRef = 0
    private var destination: MIDIEndpointRef = 0

    func start() {
        let name = "LaunchpadDeck" as CFString
        MIDIClientCreateWithBlock(name, &client) { [weak self] notification in
            // Hot-plug: rescan on any setup change.
            let type = notification.pointee.messageID
            if type == .msgObjectAdded || type == .msgObjectRemoved || type == .msgSetupChanged {
                DispatchQueue.main.async { self?.rescan() }
            }
        }

        MIDIInputPortCreateWithProtocol(client, "in" as CFString, ._1_0, &inPort) { [weak self] eventList, _ in
            self?.handle(eventList: eventList)
        }
        MIDIOutputPortCreate(client, "out" as CFString, &outPort)
        rescan()
    }

    // MARK: - Discovery

    func rescan() {
        var found: [LaunchpadDevice] = []
        var firstModel: LaunchpadModel = .unknown
        var newSource: MIDIEndpointRef = 0
        var newDest: MIDIEndpointRef = 0

        let srcCount = MIDIGetNumberOfSources()
        for i in 0..<srcCount {
            let src = MIDIGetSource(i)
            let nm = Self.name(of: src)
            let model = LaunchpadModel.detect(from: nm)
            guard model != .unknown else { continue }
            found.append(LaunchpadDevice(id: nm, displayName: nm, model: model, connected: true))
            if newSource == 0 { newSource = src; firstModel = model }
        }
        let dstCount = MIDIGetNumberOfDestinations()
        for i in 0..<dstCount {
            let dst = MIDIGetDestination(i)
            if LaunchpadModel.detect(from: Self.name(of: dst)) != .unknown {
                if newDest == 0 { newDest = dst }
            }
        }

        // Reconnect input if the active source changed.
        if newSource != connectedSource {
            if connectedSource != 0 { MIDIPortDisconnectSource(inPort, connectedSource) }
            connectedSource = newSource
            if connectedSource != 0 { MIDIPortConnectSource(inPort, connectedSource, nil) }
        }
        destination = newDest
        activeModel = firstModel
        devices = found

        Log.midi.info("Rescan: \(found.count) Launchpad(s), model=\(firstModel.rawValue)")
        onDevicesChanged?(found)
    }

    // MARK: - Incoming events

    private func handle(eventList: UnsafePointer<MIDIEventList>) {
        let model = activeModel
        var packet = eventList.pointee.packet
        let count = Int(eventList.pointee.numPackets)
        for _ in 0..<count {
            let wordCount = Int(packet.wordCount)
            withUnsafePointer(to: packet.words) { ptr in
                ptr.withMemoryRebound(to: UInt32.self, capacity: wordCount) { words in
                    for w in 0..<wordCount {
                        self.parseUMP(words[w], model: model)
                    }
                }
            }
            packet = MIDIEventPacketNext(&packet).pointee
        }
    }

    /// Parse a 32-bit Universal MIDI Packet for Note On / Note Off / CC in MIDI 1.0 channel-voice form.
    private func parseUMP(_ word: UInt32, model: LaunchpadModel) {
        let messageType = (word >> 28) & 0xF
        guard messageType == 0x2 else { return }   // MIDI 1.0 channel voice
        let status = (word >> 20) & 0xF
        let data1 = UInt8((word >> 8) & 0x7F)
        let data2 = UInt8(word & 0x7F)
        // Note On with velocity > 0 == press. (Ignore release for Phase 1.)
        guard status == 0x9, data2 > 0 else { return }
        if let index = LaunchpadProtocol.gridIndex(forNote: data1, model: model) {
            DispatchQueue.main.async { self.onPadPressed?(index) }
        } else if let row = LaunchpadProtocol.sceneRow(forNote: data1, model: model) {
            DispatchQueue.main.async { self.onSceneButton?(row) }
        }
    }

    // MARK: - Output (Phase 2)

    /// Light a single pad with the given color.
    func setLED(_ gridIndex: Int, color: LEDColor) {
        for msg in LaunchpadProtocol.ledMessages(gridIndex: gridIndex, color: color, model: activeModel) {
            send(msg)
        }
    }

    /// Light a right-column scene button.
    func setSceneLED(_ row: Int, color: LEDColor) {
        guard let n = LaunchpadProtocol.sceneNote(forRow: row, model: activeModel) else { return }
        for msg in LaunchpadProtocol.ledMessages(note: n, color: color, model: activeModel) { send(msg) }
    }

    /// Turn all 64 pads off.
    func clearAll() {
        for i in 0..<64 { setLED(i, color: .off) }
        for r in 0..<8 { setSceneLED(r, color: .off) }
    }

    /// Send a raw MIDI 1.0 byte stream (handles both short messages and SysEx).
    func send(_ bytes: [UInt8]) {
        guard destination != 0, !bytes.isEmpty else { return }
        let buffer = UnsafeMutablePointer<MIDIPacketList>.allocate(capacity: 1)
        defer { buffer.deallocate() }
        var packet = MIDIPacketListInit(buffer)
        packet = MIDIPacketListAdd(buffer, 1024, packet, 0, bytes.count, bytes)
        MIDISend(outPort, destination, buffer)
    }

    private static func name(of endpoint: MIDIEndpointRef) -> String {
        var cf: Unmanaged<CFString>?
        MIDIObjectGetStringProperty(endpoint, kMIDIPropertyDisplayName, &cf)
        return cf?.takeRetainedValue() as String? ?? ""
    }
}
