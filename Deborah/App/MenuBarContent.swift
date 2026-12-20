import SwiftUI

struct MenuBarContent: View {
    @Environment(\.openSettings) private var openSettings
    let onToggleLauncher: () -> Void

    var body: some View {
        Button("Toggle Deborah") {
            // メニューが閉じきる前にパネルを出すと、メニューにフォーカスを奪われてすぐ閉じてしまうため、少し待つ
            Task {
                try? await Task.sleep(for: .milliseconds(150))
                onToggleLauncher()
            }
        }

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
}
