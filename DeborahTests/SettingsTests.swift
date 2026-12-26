import Foundation
import Testing

struct SettingsTests {
    @Test func roundTripsSettingsFile() throws {
        let settings = AppSettings.default
        #expect(try SettingsFile.decode(SettingsFile.encode(settings)) == settings)
    }

    @Test(arguments: ["", "not json", "{}", #"{"version": 1}"#])
    func rejectsInvalidFile(text: String) {
        #expect {
            try SettingsFile.decode(Data(text.utf8))
        } throws: { error in
            guard case SettingsFile.ReadError.invalidFormat = error else { return false }
            return true
        }
    }

    @Test func rejectsNewerVersion() {
        #expect {
            try SettingsFile.decode(Data(#"{"version": 999}"#.utf8))
        } throws: { error in
            guard case SettingsFile.ReadError.unsupportedVersion(999) = error else { return false }
            return true
        }
    }

    @Test func storeSavesChanges() {
        let fileURL = FileManager.default.temporaryDirectory.appending(path: "DeborahTests-\(UUID().uuidString)/settings.json")
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }

        let store = SettingsStore(fileURL: fileURL)
        #expect(store.isFirstLaunch)
        store.settings.general.launchAtLogin = false
        store.settings.apps.removeLast()

        let reloaded = SettingsStore(fileURL: fileURL)
        #expect(!reloaded.isFirstLaunch)
        #expect(reloaded.settings == store.settings)
    }
}
