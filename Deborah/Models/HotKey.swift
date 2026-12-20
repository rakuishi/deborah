import Foundation

/// グローバルホットキー。keyCode は物理的なキーの位置（Carbon の仮想キーコード）。
struct HotKey: Codable, Hashable {
    var keyCode: UInt32
    var modifiers: Modifiers

    struct Modifiers: OptionSet, Hashable {
        let rawValue: Int

        static let control = Modifiers(rawValue: 1 << 0)
        static let option = Modifiers(rawValue: 1 << 1)
        static let shift = Modifiers(rawValue: 1 << 2)
        static let command = Modifiers(rawValue: 1 << 3)

        /// JSON での名前と表示記号。表示順は macOS の慣習（⌃⌥⇧⌘）に合わせる。
        fileprivate static let all: [(modifier: Modifiers, name: String, symbol: String)] = [
            (.control, "control", "⌃"),
            (.option, "option", "⌥"),
            (.shift, "shift", "⇧"),
            (.command, "command", "⌘"),
        ]
    }

    /// 表示用の文字列（例：「⌃⌥ G」）。
    var displayString: String {
        "\(modifiers.symbols) \(KeyCodeNames.name(for: keyCode))"
    }
}

extension HotKey.Modifiers {
    /// 修飾キーの記号（例：「⌃⌥」）。
    var symbols: String {
        Self.all.filter { contains($0.modifier) }.map(\.symbol).joined()
    }
}

extension HotKey.Modifiers: Codable {
    init(from decoder: Decoder) throws {
        let names = try decoder.singleValueContainer().decode([String].self)
        self = names.reduce(into: []) { result, name in
            if let entry = Self.all.first(where: { $0.name == name }) {
                result.insert(entry.modifier)
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(Self.all.filter { contains($0.modifier) }.map(\.name))
    }
}
