import Foundation

extension String.CompareOptions {
    /// 大文字と小文字、全角と半角、濁点の有無などを区別しない。
    /// localizedStandardContains は全角と半角を区別するため、ランチャーの検索ではこちらを使う。
    static let launcherSearch: Self = [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]
}

extension String {
    func matchesSearch(_ keyword: String) -> Bool {
        range(of: keyword, options: .launcherSearch, locale: .current) != nil
    }
}
