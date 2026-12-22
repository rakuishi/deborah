import AppKit
import ApplicationServices

/// 他のアプリを操作する許可。
///
/// macOS 27.3 では、全部のアプリを操作する許可（アクセシビリティ、キー操作の送信）は
/// スクリーンリーダーなどの支援アプリ専用になった。一般のアプリは、システム設定の
/// 「プライバシーとセキュリティ」>「システムとアプリの保護の上書き」で、すべてのアプリか、アプリごとに許可を得る。
enum ControlAccess {
    /// 許可を求めたアプリ。システムの確認は、アプリごとに起動中一度だけ出す。
    private static var requestedBundleIdentifiers: Set<String> = []

    /// 指定したアプリを操作してよいかを返す。
    /// 「最初に尋ねる」に設定されたアプリでは、初回だけシステムの確認（明日まで許可など）が出る。
    static func isAllowed(toControl bundleIdentifier: String) -> Bool {
        guard let targetKey = AXTrustedCheckSymbol.targetBundleIdentifierKey else {
            return AXIsProcessTrusted()
        }
        let prompt = !requestedBundleIdentifiers.contains(bundleIdentifier)
        requestedBundleIdentifiers.insert(bundleIdentifier)
        let options: [String: Any] = [
            targetKey: bundleIdentifier,
            // kAXTrustedCheckOptionPrompt はグローバル変数で Swift 6 では扱いにくいため、値を直接書く
            "AXTrustedCheckOptionPrompt": prompt,
        ]
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    /// 「システムとアプリの保護の上書き」（macOS 27.3 より前は「アクセシビリティ」）の設定画面を開く。
    static func openSettings() {
        openPrivacySettings(anchor: "Privacy_Accessibility")
    }

    /// 「プライバシーとセキュリティ」の、指定した項目の設定画面を開く。
    static func openPrivacySettings(anchor: String) {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)") else { return }
        NSWorkspace.shared.open(url)
    }

    /// 許可がないときに、用途を説明して設定画面へ案内する。
    static func showGuide(for appName: String) {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = String(localized: "Allow Deborah to Control “\(appName)”")
        alert.informativeText = String(localized: "Deborah needs permission to move windows and paste text. In System Settings, open Privacy & Security > Override System and App Protections, add Deborah, and choose the apps it can control.")
        alert.addButton(withTitle: String(localized: "Open System Settings"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        if alert.runModal() == .alertFirstButtonReturn {
            openSettings()
        }
    }
}

/// macOS 27.3 で追加された、操作の許可をアプリごとに確認するための定数。
/// 27.3 より前の SDK（Xcode 27.2 以前）には宣言がないため、実行時に名前で探す。27.3 より前の macOS では nil になる。
enum AXTrustedCheckSymbol {
    static let targetBundleIdentifierKey = string(named: "kAXTrustedCheckOptionTargetBundleIdentifier")
    static let allApplications = string(named: "kAXTrustedCheckTargetAllApplications")

    private static func string(named name: String) -> String? {
        // -2 は RTLD_DEFAULT（読み込み済みのすべてのライブラリから探す）。C のマクロなので Swift からは使えない
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
        return symbol.load(as: CFString?.self) as String?
    }
}
