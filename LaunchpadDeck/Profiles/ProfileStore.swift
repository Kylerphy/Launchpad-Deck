import Foundation

/// Loads and saves profiles as JSON under Application Support.
struct ProfileStore {

    static let shared = ProfileStore()

    private let dir: URL
    private let fm = FileManager.default

    init() {
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dir = base.appendingPathComponent("LaunchpadDeck/Profiles", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    private func url(for id: UUID) -> URL {
        dir.appendingPathComponent("\(id.uuidString).json")
    }

    func loadAll() -> [Profile] {
        guard let files = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        let decoder = JSONDecoder()
        let profiles = files
            .filter { $0.pathExtension == "json" }
            .compactMap { try? decoder.decode(Profile.self, from: Data(contentsOf: $0)) }
        return profiles.sorted { $0.name < $1.name }
    }

    func save(_ profile: Profile) {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(profile).write(to: url(for: profile.id))
        } catch {
            Log.store.error("Save failed: \(error.localizedDescription)")
        }
    }

    func delete(_ profile: Profile) {
        try? fm.removeItem(at: url(for: profile.id))
    }

    // MARK: - Import / Export

    func export(_ profile: Profile, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(profile).write(to: url)
    }

    func importProfile(from url: URL) throws -> Profile {
        var p = try JSONDecoder().decode(Profile.self, from: Data(contentsOf: url))
        p.id = UUID()   // avoid clobbering an existing profile
        save(p)
        return p
    }
}
