import AppKit
import Carbon

/// 指定したアプリにだけキー操作を送る。
///
/// macOS 27.3 では、すべてのアプリにキー操作を送る許可は支援アプリ専用になったため、
/// 送り先のアプリを操作する許可（ControlAccess）を得たうえで、そのアプリにだけ送る。
enum KeyEventSender {
    /// - Parameters:
    ///   - character: 送るキーの文字。キーコードは今のキーボード配列から逆引きする（Dvorak などに対応するため）
    ///   - fallbackKeyCode: 逆引きできなかったときに使う、US 配列のキーコード
    static func send(_ character: Character, fallbackKeyCode: Int, flags: CGEventFlags, to pid: pid_t) {
        let keyCode = CGKeyCode(KeyCodeNames.keyCode(for: character) ?? UInt32(fallbackKeyCode))
        let source = CGEventSource(stateID: .combinedSessionState)
        for keyDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: keyDown)
            event?.flags = flags
            event?.postToPid(pid)
        }
    }
}
