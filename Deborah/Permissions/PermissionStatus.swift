import AppKit
import ApplicationServices
import Observation

/// 設定画面に表示する権限の状態。
/// 許可が変わっても通知は来ないため、設定画面を開いたときと、Deborah が前面に戻ったときに確認し直す。
@Observable
final class PermissionStatus {
    enum AppControl {
        /// すべてのアプリを操作できる
        case allApps
        /// 一部のアプリだけ操作できる
        case someApps
        case notAllowed
    }

    enum PasteAccess {
        case allowed
        case askEachTime
        case denied
    }

    private(set) var appControl: AppControl = .notAllowed
    private(set) var pasteAccess: PasteAccess = .askEachTime

    func refresh() {
        appControl = Self.currentAppControl()
        pasteAccess = Self.currentPasteAccess()
    }

    private static func currentAppControl() -> AppControl {
        // AXIsProcessTrusted は、すべてのアプリか、少なくとも 1 つのアプリが許可されていれば true を返す
        guard AXIsProcessTrusted() else { return .notAllowed }
        guard let targetKey = AXTrustedCheckSymbol.targetBundleIdentifierKey,
              let allApplications = AXTrustedCheckSymbol.allApplications else { return .allApps }
        let options = [targetKey: allApplications] as CFDictionary
        return AXIsProcessTrustedWithOptions(options) ? .allApps : .someApps
    }

    private static func currentPasteAccess() -> PasteAccess {
        switch NSPasteboard.general.accessBehavior {
        case .alwaysAllow: .allowed
        case .alwaysDeny: .denied
        default: .askEachTime
        }
    }
}
