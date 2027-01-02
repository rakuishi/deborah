import SwiftUI

@main
struct DeborahApp: App {
    @State private var settingsStore: SettingsStore
    @State private var appState: AppState
    @State private var hotKeyCenter: HotKeyCenter
    @State private var clipboardHistory: ClipboardHistory
    private let clipboardMonitor: ClipboardMonitor
    private let hotKeyController: HotKeyController

    init() {
        let settingsStore = SettingsStore()
        let appState = AppState()
        let hotKeyCenter = HotKeyCenter()
        let clipboardHistory = ClipboardHistory()
        let clipboardMonitor = ClipboardMonitor(history: clipboardHistory, appState: appState)
        clipboardMonitor.start()

        // 初回起動のときだけ、初期設定に従ってログイン項目に登録する。
        // あとでユーザーがオフにしたら、次の起動で登録し直すことはしない
        if settingsStore.isFirstLaunch, settingsStore.settings.general.launchAtLogin {
            try? LoginItem.setEnabled(true)
        }

        _settingsStore = State(initialValue: settingsStore)
        _appState = State(initialValue: appState)
        _hotKeyCenter = State(initialValue: hotKeyCenter)
        _clipboardHistory = State(initialValue: clipboardHistory)
        self.clipboardMonitor = clipboardMonitor
        hotKeyController = HotKeyController(
            store: settingsStore,
            center: hotKeyCenter,
            searchLauncher: SearchLauncher(),
            clipboardLauncher: ClipboardLauncher(history: clipboardHistory, monitor: clipboardMonitor),
            windowManager: WindowManager()
        )
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent(hotKeys: settingsStore.settings.hotkeys, history: clipboardHistory) { [hotKeyController] action in
                hotKeyController.perform(action)
            }
        } label: {
            Image(nsImage: MenuBarIcon.image())
                .accessibilityLabel(Text(verbatim: "Deborah"))
        }

        Settings {
            SettingsView()
                .environment(settingsStore)
                .environment(appState)
                .environment(hotKeyCenter)
                .environment(clipboardHistory)
        }
    }
}
