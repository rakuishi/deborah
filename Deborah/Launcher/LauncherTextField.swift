import AppKit
import SwiftUI

/// ランチャー用の 1 行入力欄。
/// 日本語入力で変換中の Enter は確定だけにして、onSubmit を呼ばない。
/// SwiftUI の TextField では変換中かどうかを判定できないため、NSTextField を使う。
struct LauncherTextField: NSViewRepresentable {
    /// 入力欄の文字。SwiftUI の .largeTitle（macOS では 26pt）と同じにする。
    /// 入力の後ろにヒントを並べるときは、SwiftUI 側も .largeTitle で幅を測る。
    static let font = NSFont.preferredFont(forTextStyle: .largeTitle)

    @Binding var text: String
    let placeholder: String
    /// 値が変わるたびに、入力欄にフォーカスを当てて全選択する。
    let focusRequest: Int
    let onSubmit: () -> Void
    let onCancel: () -> Void
    /// ↑↓ キー。指定しないときは、入力欄の標準の動き（カーソルを先頭・末尾へ）のまま。
    var onMoveUp: (() -> Void)?
    var onMoveDown: (() -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = Self.font
        field.placeholderString = placeholder
        field.lineBreakMode = .byTruncatingTail
        field.cell?.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.delegate = context.coordinator
        field.setAccessibilityLabel(placeholder)
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        if field.stringValue != text {
            field.stringValue = text
        }
        if context.coordinator.lastFocusRequest != focusRequest {
            context.coordinator.lastFocusRequest = focusRequest
            // パネルが表示されてからフォーカスを当てる
            DispatchQueue.main.async {
                field.window?.makeFirstResponder(field)
                field.currentEditor()?.selectAll(nil)
            }
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: LauncherTextField
        var lastFocusRequest: Int?

        init(parent: LauncherTextField) {
            self.parent = parent
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            parent.text = field.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            switch commandSelector {
            case #selector(NSResponder.insertNewline(_:)):
                // 変換中の Enter は入力メソッドが確定に使うため、ここでは扱わない
                guard !textView.hasMarkedText() else { return false }
                parent.onSubmit()
                return true
            case #selector(NSResponder.cancelOperation(_:)):
                parent.onCancel()
                return true
            case #selector(NSResponder.moveUp(_:)):
                guard let onMoveUp = parent.onMoveUp else { return false }
                onMoveUp()
                return true
            case #selector(NSResponder.moveDown(_:)):
                guard let onMoveDown = parent.onMoveDown else { return false }
                onMoveDown()
                return true
            default:
                return false
            }
        }
    }
}
