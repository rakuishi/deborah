import Foundation

/// settings.json に保存し、書き出し・読み込みで別の Mac と共有する設定。
struct AppSettings: Codable, Equatable {
    static let currentVersion = 1

    var version: Int
    var hotkeys: LauncherHotKeys
    var apps: [AppShortcut]
    var general: General

    struct LauncherHotKeys: Codable, Equatable {
        var searchLauncher: HotKey?
        var clipboardLauncher: HotKey?
        var windowLeft: HotKey?
        var windowRight: HotKey?
        var windowMaximize: HotKey?
    }

    struct AppShortcut: Codable, Equatable, Identifiable {
        var id: UUID
        var bundleIdentifier: String
        var displayName: String
        var hotkey: HotKey?
    }

    struct General: Codable, Equatable {
        var launchAtLogin: Bool
    }
}

extension AppSettings {
    /// 初回起動時（settings.json がないとき）の設定。
    static let `default`: AppSettings = {
        let controlOption: HotKey.Modifiers = [.control, .option]

        func app(_ bundleIdentifier: String, _ displayName: String, keyCode: UInt32) -> AppShortcut {
            AppShortcut(
                id: UUID(),
                bundleIdentifier: bundleIdentifier,
                displayName: displayName,
                hotkey: HotKey(keyCode: keyCode, modifiers: controlOption)
            )
        }

        return AppSettings(
            version: currentVersion,
            hotkeys: LauncherHotKeys(
                searchLauncher: HotKey(keyCode: 49, modifiers: .option),
                clipboardLauncher: HotKey(keyCode: 49, modifiers: .control),
                windowLeft: HotKey(keyCode: 123, modifiers: controlOption),
                windowRight: HotKey(keyCode: 124, modifiers: controlOption),
                windowMaximize: HotKey(keyCode: 126, modifiers: controlOption)
            ),
            apps: [
                app("com.1password.1password", "1Password", keyCode: 18),
                app("com.google.android.studio", "Android Studio", keyCode: 0),
                app("com.anthropic.claudefordesktop", "Claude", keyCode: 8),
                app("com.rakuishi.EiderEditor", "EiderEditor", keyCode: 14),
                app("com.google.Chrome", "Google Chrome", keyCode: 5),
                app("com.apple.systempreferences", "System Settings", keyCode: 1),
                app("com.rakuishi.Tendril", "Tendril", keyCode: 17),
                app("com.apple.dt.Xcode", "Xcode", keyCode: 7),
            ],
            // 初回起動のときにログイン項目に登録する（DeborahApp で行う）
            general: General(launchAtLogin: true)
        )
    }()
}
