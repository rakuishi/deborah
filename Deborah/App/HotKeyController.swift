import AppKit
import Observation
import os

/// 設定とホットキーの登録を連動させ、押されたホットキーに応じて機能を呼び出す。
final class HotKeyController {
    private let store: SettingsStore
    private let center: HotKeyCenter
    private let searchLauncher: SearchLauncher
    private let clipboardLauncher: ClipboardLauncher
    private let windowManager: WindowManager
    private let logger = Logger(subsystem: "com.rakuishi.Deborah", category: "HotKeyController")

    init(
        store: SettingsStore,
        center: HotKeyCenter,
        searchLauncher: SearchLauncher,
        clipboardLauncher: ClipboardLauncher,
        windowManager: WindowManager
    ) {
        self.store = store
        self.center = center
        self.searchLauncher = searchLauncher
        self.clipboardLauncher = clipboardLauncher
        self.windowManager = windowManager
        center.onPress = { [weak self] action in
            self?.perform(action)
        }
        applySettingsAndObserve()
    }

    /// 設定が変わるたびにホットキーを登録し直す。
    private func applySettingsAndObserve() {
        withObservationTracking {
            center.setBindings(Self.bindings(from: store.settings))
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.applySettingsAndObserve()
            }
        }
    }

    func perform(_ action: HotKeyAction) {
        switch action {
        case .app(let id):
            launchApp(id: id)
        case .searchLauncher:
            // 別のパネルが開いていたら閉じてから、押されたほうを開く
            clipboardLauncher.close()
            searchLauncher.toggle()
        case .clipboardLauncher:
            searchLauncher.close()
            clipboardLauncher.toggle()
        case .windowLeft:
            windowManager.perform(.left)
        case .windowRight:
            windowManager.perform(.right)
        case .windowMaximize:
            windowManager.perform(.maximize)
        }
    }

    private func launchApp(id: UUID) {
        guard
            let app = store.settings.apps.first(where: { $0.id == id }),
            let url = NSWorkspace.shared.appURL(for: app.bundleIdentifier)
        else { return }

        Task {
            do {
                try await NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
            } catch {
                logger.error("Failed to launch \(app.bundleIdentifier, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}

extension HotKeyController {
    /// 設定から、登録するホットキーの一覧を作る。インストールされていないアプリは登録しない。
    static func bindings(from settings: AppSettings) -> [(action: HotKeyAction, hotKey: HotKey)] {
        let hotkeys = settings.hotkeys
        let launchers: [(HotKeyAction, HotKey?)] = [
            (.searchLauncher, hotkeys.searchLauncher),
            (.clipboardLauncher, hotkeys.clipboardLauncher),
            (.windowLeft, hotkeys.windowLeft),
            (.windowRight, hotkeys.windowRight),
            (.windowMaximize, hotkeys.windowMaximize),
        ]
        let apps: [(HotKeyAction, HotKey?)] = settings.apps
            .filter { NSWorkspace.shared.appURL(for: $0.bundleIdentifier) != nil }
            .map { (.app($0.id), $0.hotkey) }

        return (launchers + apps).compactMap { action, hotKey in
            hotKey.map { (action, $0) }
        }
    }

    /// 同じホットキーが複数の機能に割り当てられている機能。
    static func duplicateActions(in settings: AppSettings) -> Set<HotKeyAction> {
        let grouped = Dictionary(grouping: bindings(from: settings), by: \.hotKey)
        return Set(grouped.values.filter { $0.count > 1 }.flatMap { $0.map(\.action) })
    }
}
