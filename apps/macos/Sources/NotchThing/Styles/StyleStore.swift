import Foundation
import Observation

/// Which styles exist, which one is chosen, and which one the notch may actually wear.
/// Choosing survives a lost license: `active` falls back to Standard and returns when the license does.
@Observable
final class StyleStore {
    static let shared = StyleStore()
    static let selectionKey = "nmp.styleId"
    /// Ready-made styles ship only in official builds; tests and open builds simply have none.
    static var readyMadeDirectory: URL? { Bundle.main.resourceURL?.appendingPathComponent("styles", isDirectory: true) }

    private(set) var readyMade: [StyleSpec] = []
    private(set) var custom: [StyleSpec] = []
    private(set) var selectedID: String
    private(set) var active: NotchStyle = .standard
    /// Shown on the Settings stage only. Never saved, never worn by the notch.
    private(set) var preview: NotchStyle?
    private(set) var isEditing = false
    /// Last import problem, in words for the Styles section.
    var importProblem: String?

    let license: StylesLicense
    @ObservationIgnored let customDirectory: URL
    @ObservationIgnored private let readyMadeDirectory: URL?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var thumbnails: [String: NotchStyle] = [:]

    init(
        readyMadeDirectory: URL? = StyleStore.readyMadeDirectory,
        customDirectory: URL? = nil,
        license: StylesLicense = StylesLicense(),
        defaults: UserDefaults = .standard
    ) {
        self.readyMadeDirectory = readyMadeDirectory
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory
        self.customDirectory = customDirectory ?? support.appendingPathComponent("NotchThing/Styles", isDirectory: true)
        self.license = license
        self.defaults = defaults
        selectedID = defaults.string(forKey: Self.selectionKey) ?? NotchStyle.standard.id
        readyMade = Self.specs(in: readyMadeDirectory).sorted { ($0.order ?? 99, $0.name) < ($1.order ?? 99, $1.name) }
        custom = Self.specs(in: self.customDirectory).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        license.onChange = { [weak self] in self?.refreshActive() }
        refreshActive()
    }

    /// Builds without any styles or shop show nothing about styles at all.
    var isOffered: Bool { !readyMade.isEmpty || !custom.isEmpty || license.isForSale }

    var all: [StyleSpec] { readyMade + custom }

    func spec(_ id: String) -> StyleSpec? { all.first { $0.id == id } }

    func isCustom(_ id: String) -> Bool { custom.contains { $0.id == id } }

    /// Drawable version of any style, for previews. Never changes what the notch wears.
    func drawable(_ spec: StyleSpec, photoPixels: Int = 1600) -> NotchStyle {
        NotchStyle(spec: spec, directory: isCustom(spec.id) ? customDirectory : readyMadeDirectory, photoPixels: photoPixels)
    }

    func thumbnail(_ spec: StyleSpec) -> NotchStyle {
        if let known = thumbnails[spec.id] { return known }
        let made = drawable(spec, photoPixels: 200)
        thumbnails[spec.id] = made
        return made
    }

    func mayWear(_ id: String) -> Bool {
        id == NotchStyle.standard.id || license.owns(id, isCustom: isCustom(id))
    }

    // MARK: - Choosing

    /// A click in the gallery: unlocked styles are worn right away, locked ones are only shown.
    func choose(_ id: String) {
        isEditing = false
        if mayWear(id) {
            preview = nil
            select(id)
        } else if let spec = spec(id) {
            preview = drawable(spec)
        }
    }

    func show(draft: StyleSpec) {
        isEditing = true
        preview = NotchStyle(spec: draft, directory: customDirectory, photoPixels: 900)
    }

    func endPreview() {
        isEditing = false
        preview = nil
    }

    /// People get the style they were looking at when they paid.
    #if APPSTORE
    func buy(_ product: String) async {
        guard await license.buy(product), !isEditing, let id = preview?.id else { return }
        choose(id)
    }
    #else
    func unlock(key: String) async -> Bool {
        guard await license.unlock(key: key) else { return false }
        if let id = preview?.id { choose(id) }
        return true
    }
    #endif

    func select(_ id: String) {
        guard id == NotchStyle.standard.id || spec(id) != nil else { return }
        selectedID = id
        defaults.set(id, forKey: Self.selectionKey)
        refreshActive()
    }

    private func refreshActive() {
        guard selectedID != NotchStyle.standard.id, mayWear(selectedID), let spec = spec(selectedID) else {
            active = .standard
            return
        }
        active = drawable(spec)
    }

    // MARK: - Your own styles

    /// Saves a style people made. The photo is re-encoded, which also strips where and when it was taken.
    @discardableResult
    func save(_ draft: StyleSpec) throws -> StyleSpec {
        try FileManager.default.createDirectory(at: customDirectory, withIntermediateDirectories: true)
        var spec = draft
        spec.order = nil
        if spec.finish == .photo {
            if let data = spec.photoData {
                guard let jpeg = StylePhoto.jpeg(from: data) else { throw StyleFileError.badPhoto }
                let name = "\(spec.id)-\(UUID().uuidString.prefix(8)).jpg"
                try jpeg.write(to: customDirectory.appendingPathComponent(name), options: .atomic)
                spec.photo = name
                spec.photoData = nil
                spec.veil = nil
            }
            guard let photo = StylePhoto.load(spec: spec, directory: customDirectory, maxPixels: 400) else { throw StyleFileError.badPhoto }
            spec.veil = StylePhoto.veil(forBrightest: photo.brightest)
        } else {
            spec.photo = nil
            spec.photoData = nil
            spec.veil = nil
        }
        let previousPhoto = custom.first { $0.id == spec.id }?.photo
        try JSONEncoder().encode(spec).write(to: customDirectory.appendingPathComponent("\(spec.id).json"), options: .atomic)
        if let previousPhoto, previousPhoto != spec.photo { removePhoto(previousPhoto) }
        custom.removeAll { $0.id == spec.id }
        custom.append(spec)
        thumbnails[spec.id] = nil
        custom.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        if selectedID == spec.id { refreshActive() }
        return spec
    }

    func delete(_ id: String) {
        guard let spec = custom.first(where: { $0.id == id }) else { return }
        try? FileManager.default.removeItem(at: customDirectory.appendingPathComponent("\(id).json"))
        if let photo = spec.photo { removePhoto(photo) }
        custom.removeAll { $0.id == id }
        thumbnails[id] = nil
        if preview?.id == id { preview = nil }
        if selectedID == id { select(NotchStyle.standard.id) }
    }

    /// Opens a style someone shared. Nothing in the file is trusted; see `StyleFile`.
    func importFile(_ url: URL) {
        do {
            choose(try save(StyleFile.read(url)).id)
            importProblem = nil
        } catch {
            importProblem = (error as? StyleFileError ?? .unreadable).errorDescription
        }
    }

    private func removePhoto(_ name: String) {
        guard StylePhoto.isPlainFileName(name) else { return }
        try? FileManager.default.removeItem(at: customDirectory.appendingPathComponent(name))
    }

    private static func specs(in directory: URL?) -> [StyleSpec] {
        guard let directory, let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else { return [] }
        return files.filter { $0.pathExtension == "json" }.compactMap { file in
            guard let data = try? Data(contentsOf: file), let spec = try? JSONDecoder().decode(StyleSpec.self, from: data),
                  spec.id == file.deletingPathExtension().lastPathComponent else { return nil }
            return spec
        }
    }
}
