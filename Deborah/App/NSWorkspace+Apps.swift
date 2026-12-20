import AppKit

/// アプリの場所・アイコン・表示名の取得をまとめる（検索ランチャー、クリップボード履歴、ショートカットで使う）。
extension NSWorkspace {
    /// Bundle ID のアプリの場所。インストールされていなければ nil。
    func appURL(for bundleIdentifier: String) -> URL? {
        urlForApplication(withBundleIdentifier: bundleIdentifier)
    }

    func appIcon(at url: URL) -> NSImage {
        icon(forFile: url.path(percentEncoded: false))
    }

    /// 言語設定に合わせた表示名（例：「システム設定」）。拡張子を表示する設定でも .app を付けない。
    func appDisplayName(at url: URL) -> String {
        let name = FileManager.default.displayName(atPath: url.path(percentEncoded: false))
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }
}
