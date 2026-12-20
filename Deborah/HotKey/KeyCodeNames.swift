import Carbon
import Foundation

/// キーコードから表示名への変換。
/// 文字キーは今のキーボード配列（UCKeyTranslate）から作り、特殊キーは記号で固定表示する。
enum KeyCodeNames {
    private static let specialNames: [UInt32: String] = [
        36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 53: "⎋", 117: "⌦",
        115: "↖", 119: "↘", 116: "⇞", 121: "⇟",
        123: "←", 124: "→", 125: "↓", 126: "↑",
        102: "英数", 104: "かな",
    ]

    private static let functionKeyNames: [UInt32: String] = [
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
        105: "F13", 107: "F14", 113: "F15", 106: "F16", 64: "F17", 79: "F18",
        80: "F19", 90: "F20",
    ]

    static func name(for keyCode: UInt32) -> String {
        if let name = specialNames[keyCode] ?? functionKeyNames[keyCode] {
            return name
        }
        if let character = translate(keyCode) {
            return character.uppercased()
        }
        return "#\(keyCode)"
    }

    /// ファンクションキーは修飾キーなしでも登録できる。
    static func isFunctionKey(_ keyCode: UInt32) -> Bool {
        functionKeyNames[keyCode] != nil
    }

    /// 今の ASCII 入力用キーボード配列で、指定した文字を入力するキーのキーコードを返す。
    /// Dvorak などでは QWERTY と位置が違うため、配列から逆引きする。
    static func keyCode(for character: Character) -> UInt32? {
        let target = String(character).lowercased()
        return (0..<128).first { keyCode in
            specialNames[UInt32(keyCode)] == nil && translate(UInt32(keyCode))?.lowercased() == target
        }.map(UInt32.init)
    }

    /// 今の ASCII 入力用キーボード配列で、修飾キーなしで押したときの文字を返す。
    /// 日本語入力中でも英字配列（JIS なら「英数」側）を使う。
    private static func translate(_ keyCode: UInt32) -> String? {
        guard
            let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
            let layoutPointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }

        let layoutData = Unmanaged<CFData>.fromOpaque(layoutPointer).takeUnretainedValue() as Data
        var deadKeyState: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)

        let status = layoutData.withUnsafeBytes { buffer -> OSStatus in
            guard let layout = buffer.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else {
                return OSStatus(paramErr)
            }
            return UCKeyTranslate(
                layout,
                UInt16(keyCode),
                UInt16(kUCKeyActionDisplay),
                0,
                UInt32(LMGetKbdType()),
                OptionBits(1 << kUCKeyTranslateNoDeadKeysBit),
                &deadKeyState,
                characters.count,
                &length,
                &characters
            )
        }

        guard status == noErr, length > 0 else { return nil }
        let string = String(utf16CodeUnits: characters, count: length)
        return string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : string
    }
}
