import AppKit

/// 検索ランチャーで探せるアプリ。
struct AppEntry: Identifiable, Equatable {
    let url: URL
    /// 表示名（言語設定に合わせた名前。例：「システム設定」）
    let name: String
    /// ファイル名から .app を除いた名前（例：「System Settings」）。表示名と違えば、こちらでも探せる
    let fileName: String

    var id: URL { url }

    var icon: NSImage {
        NSWorkspace.shared.appIcon(at: url)
    }
}

/// アプリケーションフォルダにあるアプリの一覧。
enum AppIndex {
    /// 探す場所。直下と、その中のフォルダ（.app 以外）を 1 段だけ見る。
    private static var searchDirectories: [URL] {
        [
            URL(filePath: "/Applications"),
            URL(filePath: "/System/Applications"),
            // Safari の本体。/Applications/Safari.app はここを指す隠しのリンクで、隠しファイルを除くと見つからない
            URL(filePath: "/System/Cryptexes/App/System/Applications"),
            FileManager.default.homeDirectoryForCurrentUser.appending(path: "Applications"),
        ] + xcodeBundledAppDirectories
    }

    /// Xcode の中にある同梱アプリ（Instruments、Icon Composer など）の場所。
    /// Xcode を /Applications 以外に置いた場合や、ベータ版と並べている場合も探せるよう、Bundle ID から探す。
    private static var xcodeBundledAppDirectories: [URL] {
        NSWorkspace.shared.urlsForApplications(withBundleIdentifier: "com.apple.dt.Xcode").flatMap { xcode in
            [
                xcode.appending(path: "Contents/Applications"),
                xcode.appending(path: "Contents/Developer/Applications"),
            ]
        }
    }

    /// アプリの一覧を読み込む。フォルダを数個見るだけなので、パネルを開くたびに呼んでよい。
    static func load() -> [AppEntry] {
        var entries: [URL: AppEntry] = [:]
        for directory in searchDirectories {
            for url in contents(of: directory) {
                if url.pathExtension == "app" {
                    entries[url] = entry(for: url)
                } else if isDirectory(url) {
                    // 「ユーティリティ」や、メーカーごとのフォルダの中も探す
                    for child in contents(of: url) where child.pathExtension == "app" {
                        entries[child] = entry(for: child)
                    }
                }
            }
        }
        return Array(entries.values)
    }

    private static func entry(for url: URL) -> AppEntry {
        AppEntry(
            url: url,
            name: NSWorkspace.shared.appDisplayName(at: url),
            fileName: url.deletingPathExtension().lastPathComponent
        )
    }

    private static func contents(of directory: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )) ?? []
    }

    private static func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
    }
}
