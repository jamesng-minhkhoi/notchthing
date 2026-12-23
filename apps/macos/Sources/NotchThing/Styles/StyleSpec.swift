import Foundation

/// The one format every style uses: ready-made styles, styles people make, and shared `.notchstyle` files.
/// Anything left out is worked out from the card, so a file with only a name and a card color is complete.
struct StyleSpec: Codable, Equatable, Identifiable, Sendable {
    enum Finish: String, Codable, CaseIterable, Sendable { case plain, brushed, dots, photo }
    enum Gauges: String, Codable, CaseIterable, Sendable { case smooth, segments }

    static let currentVersion = 1

    var version = Self.currentVersion
    var id: String
    var name: String
    var finish: Finish = .plain
    var card: StyleColor
    var ink: StyleColor?
    var sub: StyleColor?
    var accent: StyleColor?
    var shellAccent: StyleColor?
    var gauges: Gauges = .smooth
    var monospaced: Bool?
    /// Plugin colors all become the text color; plugins already say every status in words or shapes too.
    var oneInk: Bool?
    var cornerRadius: Double?
    /// Keyed by `NotchColorToken`.
    var tokens: [String: StyleColor]?
    /// How much a photo is darkened, 0...1.
    var veil: Double?
    /// File name next to the style file.
    var photo: String?
    /// The photo itself, only in shared files.
    var photoData: Data?
    /// Gallery order of ready-made styles.
    var order: Int?

    private enum CodingKeys: String, CodingKey {
        case version, id, name, finish, card, ink, sub, accent, shellAccent, gauges, monospaced, oneInk
        case cornerRadius, tokens, veil, photo, photoData, order
    }

    init(id: String, name: String, card: StyleColor) {
        self.id = id
        self.name = name
        self.card = card
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        version = try box.decodeIfPresent(Int.self, forKey: .version) ?? Self.currentVersion
        id = try box.decode(String.self, forKey: .id)
        name = try box.decode(String.self, forKey: .name)
        finish = try box.decodeIfPresent(Finish.self, forKey: .finish) ?? .plain
        card = try box.decode(StyleColor.self, forKey: .card)
        ink = try box.decodeIfPresent(StyleColor.self, forKey: .ink)
        sub = try box.decodeIfPresent(StyleColor.self, forKey: .sub)
        accent = try box.decodeIfPresent(StyleColor.self, forKey: .accent)
        shellAccent = try box.decodeIfPresent(StyleColor.self, forKey: .shellAccent)
        gauges = try box.decodeIfPresent(Gauges.self, forKey: .gauges) ?? .smooth
        monospaced = try box.decodeIfPresent(Bool.self, forKey: .monospaced)
        oneInk = try box.decodeIfPresent(Bool.self, forKey: .oneInk)
        cornerRadius = try box.decodeIfPresent(Double.self, forKey: .cornerRadius)
        tokens = try box.decodeIfPresent([String: StyleColor].self, forKey: .tokens)
        veil = try box.decodeIfPresent(Double.self, forKey: .veil)
        photo = try box.decodeIfPresent(String.self, forKey: .photo)
        photoData = try box.decodeIfPresent(Data.self, forKey: .photoData)
        order = try box.decodeIfPresent(Int.self, forKey: .order)
    }
}
