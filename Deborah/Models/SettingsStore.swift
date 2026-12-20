import Foundation
import Observation
import os

/// 設定を ~/Library/Application Support/Deborah/settings.json に読み書きする。
@Observable
final class SettingsStore {
    var settings: AppSettings {
        didSet {
            guard settings != oldValue else { return }
            save()
        }
    }

    /// settings.json がなく、初期設定で始めたとき（初回起動）に true。
    let isFirstLaunch: Bool

    private let fileURL: URL
    private let logger = Logger(subsystem: "com.rakuishi.Deborah", category: "SettingsStore")

    init(fileURL: URL = SettingsStore.defaultFileURL) {
        self.fileURL = fileURL
        if let loaded = Self.load(from: fileURL) {
            settings = loaded
            isFirstLaunch = false
        } else {
            settings = .default
            isFirstLaunch = true
            save()
        }
    }

    static var defaultFileURL: URL {
        URL.applicationSupportDirectory
            .appending(path: "Deborah", directoryHint: .isDirectory)
            .appending(path: "settings.json", directoryHint: .notDirectory)
    }

    private static func load(from url: URL) -> AppSettings? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? SettingsFile.decode(data)
    }

    private func save() {
        do {
            let data = try SettingsFile.encode(settings)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: .atomic)
        } catch {
            logger.error("Failed to save settings: \(error.localizedDescription)")
        }
    }
}
