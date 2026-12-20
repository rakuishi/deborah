import AppKit
import SwiftUI
import os

/// メニューバーから設定ウインドウを開き、確実に前面に出す。
///
/// LSUIElement のアプリでは、openSettings() だけだと次のようなときに「開かない」ように見える。
/// - Deborah が前面のアプリでないため、ウインドウが他のアプリの後ろに出る
/// - すでに開いている設定ウインドウが、別の操作スペースにあるか、しまわれている（openSettings() は何もしない）
/// - メニューを閉じる途中で前面化を頼むと、システムに無視されることがある
/// そこで、前面化 → openSettings() → 少し待ってからウインドウを探して前に出す、の順に行う。
enum SettingsWindowOpener {
    /// SwiftUI の Settings シーンが作るウインドウの識別子。
    private static let windowIdentifier = "com_apple_SwiftUI_Settings_window"

    /// メニューが閉じて、ウインドウが作られるのを待つ時間。
    private static let delay: Duration = .milliseconds(150)

    private static let logger = Logger(subsystem: "com.rakuishi.Deborah", category: "SettingsWindowOpener")

    /// ランチャーなど、`@Environment(\.openSettings)` を直接使えない AppKit 側から開くための保存先。
    /// SwiftUI のビューが表示されたときに `registersOpenSettings()` で入れておく。
    static var action: OpenSettingsAction?

    static func open(with openSettings: OpenSettingsAction) {
        action = openSettings
        NSApp.activate()
        openSettings()
        Task {
            try? await Task.sleep(for: delay)
            bringToFront()
        }
    }

    /// 保存しておいた openSettings で開く。まだ保存されていなければ何もしない。
    static func open() {
        guard let action else {
            logger.error("openSettings is not registered yet")
            return
        }
        open(with: action)
    }

    private static func bringToFront() {
        guard let window = NSApp.windows.first(where: { $0.identifier?.rawValue == windowIdentifier }) else {
            logger.error("Settings window not found after openSettings()")
            return
        }
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        // 別の操作スペースに残っていても、今のスペースに持ってくる
        window.collectionBehavior.insert(.moveToActiveSpace)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }
}

extension View {
    /// このビューの openSettings を保存し、AppKit 側から `SettingsWindowOpener.open()` で設定を開けるようにする。
    func registersOpenSettings() -> some View {
        modifier(OpenSettingsRegistrar())
    }
}

private struct OpenSettingsRegistrar: ViewModifier {
    @Environment(\.openSettings) private var openSettings

    func body(content: Content) -> some View {
        content.onAppear {
            SettingsWindowOpener.action = openSettings
        }
    }
}
