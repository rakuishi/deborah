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
    /// 完全一致、前方一致、途中の一致の順に優先する。同じなら点数（よく開くほど高い）が高いほう、
    /// それも同じなら名前が短いほうを選ぶ。
    static func bestMatch(
        for query: String,
        in items: [LauncherItem],
        score: (LauncherItem) -> Double
    ) -> LauncherItem? {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return nil }

        // 小さいほど優先する
        func rank(_ item: LauncherItem) -> (Int, Double, Int)? {
            let names = item.searchNames
            let match: Int
            if names.contains(where: { isEqual($0, query) }) {
                match = 0
            } else if names.contains(where: { hasPrefix($0, query) }) {
                match = 1
            } else if names.contains(where: { $0.localizedStandardContains(query) }) {
                match = 2
            } else {
                return nil
            }
            return (match, -score(item), item.name.count)
        }

        return items
            .compactMap { item in rank(item).map { (item, $0) } }
            .min { a, b in a.1 < b.1 }?
            .0
    }

    private static let compareOptions: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]

    private static func isEqual(_ name: String, _ query: String) -> Bool {
        name.compare(query, options: compareOptions) == .orderedSame
    }

    private static func hasPrefix(_ name: String, _ query: String) -> Bool {
        name.range(of: query, options: compareOptions.union(.anchored)) != nil
    }
}
