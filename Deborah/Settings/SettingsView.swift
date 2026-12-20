import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") {
                GeneralSettingsView()
            }
            Tab("Shortcuts", systemImage: "keyboard") {
                ShortcutSettingsView()
            }
            Tab("Clipboard", systemImage: "list.clipboard") {
                ClipboardSettingsView()
            }
        }
        .frame(width: 600, height: 520)
    }
}

#Preview {
    SettingsView()
        .environment(SettingsStore())
        .environment(AppState())
        .environment(HotKeyCenter())
        .environment(ClipboardHistory())
}
