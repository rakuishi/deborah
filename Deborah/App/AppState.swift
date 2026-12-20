import Observation

/// 設定ファイルに保存しない、実行中だけの状態。
@Observable
final class AppState {
    /// クリップボード履歴を記録するかどうか。メニューバーと設定画面で共有する。
    var isClipboardRecordingEnabled = true
}
