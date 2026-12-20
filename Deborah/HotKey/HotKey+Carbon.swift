import AppKit
import Carbon

extension HotKey.Modifiers {
    /// NSEvent の修飾キーから変換する。⌘⌥⌃⇧ 以外（Caps Lock、fn など）は無視する。
    init(_ flags: NSEvent.ModifierFlags) {
        self = []
        if flags.contains(.control) { insert(.control) }
        if flags.contains(.option) { insert(.option) }
        if flags.contains(.shift) { insert(.shift) }
        if flags.contains(.command) { insert(.command) }
    }

    /// RegisterEventHotKey に渡す Carbon の修飾キー。
    var carbonFlags: UInt32 {
        var flags = 0
        if contains(.control) { flags |= controlKey }
        if contains(.option) { flags |= optionKey }
        if contains(.shift) { flags |= shiftKey }
        if contains(.command) { flags |= cmdKey }
        return UInt32(flags)
    }
}
