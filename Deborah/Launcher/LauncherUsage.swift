import Foundation
import os

/// 検索ランチャーからアプリを開いた回数。候補の並び順に使う。
/// 設定の書き出しに混ざらないよう、settings.json とは別の usage.json に保存する。
final class LauncherUsage {
    /// 1 回開くと 1 点。時間がたつと減り、最近よく開くアプリほど高くなる。
    private struct Entry: Codable {
        var score: Double
        var date: Date

        func score(at now: Date) -> Double {
            let elapsed = max(0, now.timeIntervalSince(date))
            return score * pow(0.5, elapsed / LauncherUsage.halfLife)
        }
    }

    /// 点数が半分になるまでの時間（2 週間）。
    private static let halfLife: TimeInterval = 14 * 24 * 60 * 60

    /// アプリの場所（パス）ごとの記録。Bundle ID は読むのに時間がかかり、入力のたびに調べるのに向かない。
    private var entries: [String: Entry]
    private let fileURL: URL
    private let logger = Logger(subsystem: "com.rakuishi.Deborah", category: "LauncherUsage")

    init(fileURL: URL = LauncherUsage.defaultFileURL) {
        self.fileURL = fileURL
        // ファイルがない、または読めないときは、記録なしから始める
        entries = (try? Data(contentsOf: fileURL))
            .flatMap { try? JSONDecoder().decode([String: Entry].self, from: $0) } ?? [:]
    }

    static var defaultFileURL: URL {
        SettingsStore.defaultFileURL
            .deletingLastPathComponent()
            .appending(path: "usage.json", directoryHint: .notDirectory)
    }

    func score(for item: LauncherItem, now: Date = .now) -> Double {
        guard case .app(let app) = item else { return 0 }
        return entries[key(for: app)]?.score(at: now) ?? 0
    }

    func record(_ app: AppEntry, now: Date = .now) {
        let key = key(for: app)
        let score = entries[key]?.score(at: now) ?? 0
        entries[key] = Entry(score: score + 1, date: now)
        save()
    }

    private func key(for app: AppEntry) -> String {
        app.url.path(percentEncoded: false)
    }

    private func save() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(entries)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: .atomic)
        } catch {
            logger.error("Failed to save usage: \(error.localizedDescription)")
        }
    }
}
