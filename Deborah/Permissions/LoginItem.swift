import os
import ServiceManagement

/// ログイン時に Deborah を起動するための、ログイン項目の登録と解除。
///
/// 登録の状態はシステム設定の「ログイン項目と機能拡張」でも変えられるため、
/// settings.json の値ではなく、SMAppService の状態を正とする。
enum LoginItem {
    enum Status {
        case enabled
        /// 登録したが、システム設定でユーザーの承認を待っている
        case requiresApproval
        case disabled
    }

    private static let logger = Logger(subsystem: "com.rakuishi.Deborah", category: "LoginItem")

    static var status: Status {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        default: .disabled
        }
    }

    /// 登録または解除する。失敗したときはエラーを投げる（呼び出し側でユーザーに伝える）。
    static func setEnabled(_ enabled: Bool) throws {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            logger.error("Failed to \(enabled ? "register" : "unregister") login item: \(error.localizedDescription)")
            throw error
        }
    }

    /// システム設定の「ログイン項目と機能拡張」を開く。
    static func openSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
