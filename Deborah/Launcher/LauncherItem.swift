import Foundation

/// 検索ランチャーの候補。アプリとシステム操作を同じ基準で探す。
enum LauncherItem: Equatable {
    case app(AppEntry)
    case command(SystemCommand)

    /// 表示名。
    var name: String {
        switch self {
        case .app(let app): app.name
        case .command(let command): command.name
        }
    }

    /// 探すときに使う名前（表示名を含む）。
    var searchNames: [String] {
        switch self {
        case .app(let app): [app.name, app.fileName]
        case .command(let command): [command.name] + command.aliases
        }
    }

    /// 入力に部分一致する候補のうち、一番それらしいものを返す。
    /// 前方一致を優先し、同じなら名前が短いほうを選ぶ。
    static func bestMatch(for query: String, in items: [LauncherItem]) -> LauncherItem? {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return nil }

        func rank(_ item: LauncherItem) -> (Int, Int)? {
            let names = item.searchNames
            if names.contains(where: { hasPrefix($0, query) }) {
                return (0, item.name.count)
            }
            if names.contains(where: { $0.localizedStandardContains(query) }) {
                return (1, item.name.count)
            }
            return nil
        }

        return items
            .compactMap { item in rank(item).map { (item, $0) } }
            .min { a, b in a.1 < b.1 }?
            .0
    }

    private static func hasPrefix(_ name: String, _ query: String) -> Bool {
        name.range(of: query, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive, .anchored]) != nil
    }
}
