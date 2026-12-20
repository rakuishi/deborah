import AppKit
import Carbon
import os

/// クリップボードに書き戻したテキストを、前面のアプリに貼り付ける。
///
/// 貼り付け先のアプリを操作する許可（ControlAccess）がなければ何もしない（クリップボードへの書き戻しだけになる）。
enum AutoPaster {
    /// パネルが閉じて、元のウィンドウにフォーカスが戻るのを待つ時間。
    private static let delay: Duration = .milliseconds(50)

    private static let logger = Logger(subsystem: "com.rakuishi.Deborah", category: "AutoPaster")

    static func paste() {
        guard let app = NSWorkspace.shared.frontmostApplication,
              let bundleIdentifier = app.bundleIdentifier
        else { return }

        guard ControlAccess.isAllowed(toControl: bundleIdentifier) else {
            logger.notice("Not allowed to control \(bundleIdentifier, privacy: .public); skipped auto paste")
            return
        }

        let pid = app.processIdentifier
        Task {
            try? await Task.sleep(for: delay)
            postCommandV(to: pid)
        }
    }

    // MARK: - 入力

    /// 貼り付け先のアプリにだけ ⌘V を送る。
    /// アクセシビリティで入力欄に文字を直接入れる方法もあるが、Electron 製のアプリなどでは入力欄を取得できない。
    /// アプリ自身の貼り付けとして扱われるよう、どのアプリでも ⌘V を送る。
    private static func postCommandV(to pid: pid_t) {
        let keyCode = CGKeyCode(KeyCodeNames.keyCode(for: "v") ?? UInt32(kVK_ANSI_V))
        let source = CGEventSource(stateID: .combinedSessionState)
        for keyDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: keyDown)
            event?.flags = .maskCommand
            event?.postToPid(pid)
        }
    }
}
