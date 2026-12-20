import SwiftUI
import UniformTypeIdentifiers

/// 設定の書き出し・読み込みに使うファイルの形式（settings.json と同じ JSON）。
enum SettingsFile {
    static let defaultFileName = "Deborah Settings"

    enum ReadError: LocalizedError {
        /// JSON として読めない、または Deborah の設定の形をしていない
        case invalidFormat
        /// 新しいバージョンの Deborah で作られた形式
        case unsupportedVersion(Int)

        var errorDescription: String? {
            switch self {
            case .invalidFormat:
                String(localized: "The file isn’t a Deborah settings file.")
            case .unsupportedVersion(let version):
                String(localized: "This settings file was made by a newer version of Deborah (format \(version)).")
            }
        }
    }

    static func encode(_ settings: AppSettings) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(settings)
    }

    /// 形式とバージョンを確かめてから読む。今の設定には反映しない。
    static func decode(_ data: Data) throws -> AppSettings {
        // まずバージョンだけを読み、未対応の形式なら中身を読む前に断る
        struct VersionProbe: Decodable {
            let version: Int
        }
        guard let probe = try? JSONDecoder().decode(VersionProbe.self, from: data) else {
            throw ReadError.invalidFormat
        }
        guard probe.version <= AppSettings.currentVersion else {
            throw ReadError.unsupportedVersion(probe.version)
        }
        guard let settings = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            throw ReadError.invalidFormat
        }
        return settings
    }
}

/// fileExporter に渡すための入れ物。
struct SettingsDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]

    let data: Data

    @MainActor
    init(settings: AppSettings) throws {
        data = try SettingsFile.encode(settings)
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw SettingsFile.ReadError.invalidFormat
        }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
