import AppKit
import Carbon
import os

/// 検索ランチャーから実行できる、Mac のシステム操作。
enum SystemCommand: CaseIterable, Identifiable {
    case sleep
    case restart
    case lockScreen

    var id: Self { self }

    /// 表示名（言語設定に合わせた名前）。
    var name: String {
        switch self {
        case .sleep: String(localized: "Sleep")
        case .restart: String(localized: "Restart")
        case .lockScreen: String(localized: "Lock Screen")
        }
    }

    /// 表示名のほかに探せる名前。日本語の表示でも英語で探せるようにし、日本語入力の変換前（ひらがな）でも一致させる。
    var aliases: [String] {
        switch self {
        case .sleep: ["Sleep", "すりーぷ"]
        case .restart: ["Restart", "Reboot", "さいきどう"]
        case .lockScreen: ["Lock Screen", "ロック", "ろっく"]
        }
    }

    var systemImage: String {
        switch self {
        case .sleep: "sleep"
        case .restart: "restart.circle"
        case .lockScreen: "lock.circle"
        }
    }

    /// パネルが閉じて、元のアプリにフォーカスが戻るのを待つ時間。
    private static let delay: Duration = .milliseconds(50)

    private static let logger = Logger(subsystem: "com.rakuishi.Deborah", category: "SystemCommand")

    /// 実行する。パネルを閉じたあとに呼ぶ。
    func perform() {
        Task {
            try? await Task.sleep(for: Self.delay)
            switch self {
            case .sleep:
                Self.sleep()
            case .restart:
                Self.showRestartDialog()
            case .lockScreen:
                Self.lockScreen()
            }
        }
    }

    /// pmset（電源を管理するコマンド）で、すぐにスリープする。sleepnow は管理者の権限なしで使える。
    private static func sleep() {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/pmset")
        process.arguments = ["sleepnow"]
        do {
            try process.run()
        } catch {
            logger.error("Failed to run pmset sleepnow: \(error.localizedDescription, privacy: .public)")
            NSSound.beep()
        }
    }

    /// macOS 標準の「再起動しますか？」の確認画面を出す（loginwindow に頼む）。
    /// すぐに再起動せず確認を挟むことで、押し間違えても保存していない作業を失わない。
    private static func showRestartDialog() {
        let target = NSAppleEventDescriptor(bundleIdentifier: "com.apple.loginwindow")
        let event = NSAppleEventDescriptor(
            eventClass: AEEventClass(kCoreEventClass),
            eventID: AEEventID(kAEShowRestartDialog),
            targetDescriptor: target,
            returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID)
        )
        do {
            try event.sendEvent(options: [.noReply], timeout: 5)
        } catch {
            logger.error("Failed to show the restart dialog: \(error.localizedDescription, privacy: .public)")
            NSSound.beep()
        }
    }

    /// 前面のアプリに ⌃⌘Q（アップルメニューの「ロック画面」）を送る。
    /// 画面をロックする公開された API はないため、どのアプリにもあるメニューのショートカットを使う。
    private static func lockScreen() {
        guard let app = NSWorkspace.shared.frontmostApplication,
              let bundleIdentifier = app.bundleIdentifier
        else { return }

        guard ControlAccess.isAllowed(toControl: bundleIdentifier) else {
            logger.notice("Not allowed to control \(bundleIdentifier, privacy: .public); couldn't lock the screen")
            ControlAccess.showGuide(for: app.localizedName ?? bundleIdentifier)
            return
        }
        KeyEventSender.send("q", fallbackKeyCode: kVK_ANSI_Q, flags: [.maskControl, .maskCommand], to: app.processIdentifier)
    }
}
