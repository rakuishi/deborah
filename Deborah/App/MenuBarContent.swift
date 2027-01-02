import SwiftUI

struct MenuBarContent: View {
    @Environment(\.openSettings) private var openSettings
    let hotKeys: AppSettings.LauncherHotKeys
    let history: ClipboardHistory
    let onPerform: (HotKeyAction) -> Void

    var body: some View {
        launcherButton("Toggle Deborah", action: .searchLauncher, hotKey: hotKeys.searchLauncher)
        launcherButton("Open Clipboard History", action: .clipboardLauncher, hotKey: hotKeys.clipboardLauncher)
        // 設定画面の「履歴を消去」と同じく、確認なしですぐ削除する
        Button("Clear Clipboard History") {
            history.clear()
        }
        .disabled(history.items.isEmpty)

        Divider()

        Button("Settings…") {
            SettingsWindowOpener.open(with: openSettings)
        }
        .keyboardShortcut(",")

        Divider()

        Button("Quit Deborah") {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private func launcherButton(_ title: LocalizedStringKey, action: HotKeyAction, hotKey: HotKey?) -> some View {
        Button(title) {
            // メニューが閉じきる前にパネルを出すと、メニューにフォーカスを奪われてすぐ閉じてしまうため、少し待つ
            Task {
                try? await Task.sleep(for: .milliseconds(150))
                onPerform(action)
            }
        }
        .keyboardShortcut(hotKey?.keyboardShortcut)
    }
}
