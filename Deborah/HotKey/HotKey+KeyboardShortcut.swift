import AppKit
import SwiftUI

extension HotKey {
    /// メニューの項目に表示するショートカット。メニューで表せないキー（英数・かななど）なら nil。
    var keyboardShortcut: KeyboardShortcut? {
        guard let key = KeyCodeNames.keyEquivalent(for: keyCode) else { return nil }
        // 登録したキーのまま表示するよう、キーボード配列に合わせた自動の置き換えはしない
        return KeyboardShortcut(key, modifiers: modifiers.eventModifiers, localization: .custom)
    }
}

private extension HotKey.Modifiers {
    var eventModifiers: EventModifiers {
        var result: EventModifiers = []
        if contains(.control) { result.insert(.control) }
        if contains(.option) { result.insert(.option) }
        if contains(.shift) { result.insert(.shift) }
        if contains(.command) { result.insert(.command) }
        return result
    }
}

private extension KeyCodeNames {
    static let specialKeyEquivalents: [UInt32: KeyEquivalent] = [
        36: .return, 48: .tab, 49: .space, 51: .delete, 53: .escape, 117: .deleteForward,
        115: .home, 119: .end, 116: .pageUp, 121: .pageDown,
        123: .leftArrow, 124: .rightArrow, 125: .downArrow, 126: .upArrow,
    ]

    static func keyEquivalent(for keyCode: UInt32) -> KeyEquivalent? {
        if let key = specialKeyEquivalents[keyCode] {
            return key
        }
        let name = name(for: keyCode)
        if isFunctionKey(keyCode), let number = Int(name.dropFirst()),
           let scalar = Unicode.Scalar(NSF1FunctionKey + number - 1) {
            return KeyEquivalent(Character(scalar))
        }
        // 文字のキーだけを表す。「英数」や「#10」のような名前は 2 文字以上になる
        let lowercased = name.lowercased()
        return lowercased.count == 1 ? lowercased.first.map { KeyEquivalent($0) } : nil
    }
}
