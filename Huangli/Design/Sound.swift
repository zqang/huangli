import AudioToolbox

/// Short sounds of paper, wood and stone. System sounds obey the silent switch and do not stop the user's music.
/// `Tools/make-sounds.py` makes the files.
nonisolated enum Sound: String, CaseIterable {
    case tear, blocks, stamp

    private static let ids: [Sound: SystemSoundID] = Dictionary(uniqueKeysWithValues: allCases.compactMap { sound in
        guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav") else { return nil }
        var id: SystemSoundID = 0
        return AudioServicesCreateSystemSoundID(url as CFURL, &id) == noErr ? (sound, id) : nil
    })

    /// iOS needs up to half a second to open the first sound, so the app does it at the start and not during a tear.
    static func load() { Task.detached(priority: .utility) { _ = ids } }
    var isLoaded: Bool { Self.ids[self] != nil }
    func play() { if let id = Self.ids[self] { AudioServicesPlaySystemSound(id) } }
}
