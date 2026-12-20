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
            // アクセシビリティで入力欄に文字を直接入れる方法もあるが、Electron 製のアプリなどでは入力欄を取得できない。
            // アプリ自身の貼り付けとして扱われるよう、どのアプリでも ⌘V を送る。
            KeyEventSender.send("v", fallbackKeyCode: kVK_ANSI_V, flags: .maskCommand, to: pid)
        }
    }
}
