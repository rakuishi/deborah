import AppKit

/// ランチャー用のフローティングパネル。
/// nonactivatingPanel にすることで、前面のアプリからフォーカスを奪わずにキー入力だけ受け取る。
/// 閉じると元のアプリにそのまま入力が戻る。
final class LauncherPanel: NSPanel {
    /// Esc が押されたとき。
    var onCancel: (() -> Void)?
    /// ⌘, が押されたとき。
    var onOpenSettings: (() -> Void)?
    /// ⌘ 付きのキーが押されたとき（⌘, より先に聞く）。扱ったら true を返す。
    var onKeyEquivalent: ((NSEvent) -> Bool)?
    /// パネルの外をクリックしたときなど、キーウインドウでなくなったとき。
    var onResignKey: (() -> Void)?

    /// - Parameters:
    ///   - contentView: NSHostingView を渡す。表示するときに、その fittingSize の大きさで開く
    ///   - close: パネルを閉じる処理。パネルの外をクリックしたときと、⌘, で設定を開くときに呼ぶ
    init(contentView: NSView, close: @escaping () -> Void) {
        super.init(
            contentRect: .zero,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        animationBehavior = .utilityWindow
        self.contentView = contentView
        onResignKey = close
        onOpenSettings = {
            close()
            SettingsWindowOpener.open()
        }
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }

    /// メニューバーのメニューが開いていなくても、ほかの Mac アプリと同じく ⌘, で設定を開けるようにする。
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if onKeyEquivalent?(event) == true {
            return true
        }
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if modifiers.subtracting(.capsLock) == .command, event.charactersIgnoringModifiers == "," {
            onOpenSettings?()
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    /// 入力中のまま隠すと、開き直したときに古いフィールドエディタと入力欄の文字が重なって描かれる。
    /// 隠す前に入力を終わらせ、次に開いたときに入力をやり直させる。
    override func orderOut(_ sender: Any?) {
        makeFirstResponder(nil)
        super.orderOut(sender)
    }

    override func resignKey() {
        super.resignKey()
        onResignKey?()
    }

    /// マウスカーソルがある画面に表示する。左右は中央、上端は中身の高さによらず同じ位置にする
    /// （検索ランチャーとクリップボード履歴で、検索欄の位置をそろえるため）。
    func showOnActiveScreen() {
        if let contentView {
            setContentSize(contentView.fittingSize)
        }

        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouseLocation, $0.frame, false) } ?? NSScreen.main
        if let visibleFrame = screen?.visibleFrame {
            // クリップボード履歴のパネルが中央より少し下に来る上端。
            // 低い画面では、パネルの下が画面から出ないところまで上げ、それでも収まらなければ検索欄を優先する
            let height = ClipboardLauncherView.panelHeight
            let padding = LauncherStyle.outerPadding
            let top = min(
                max(visibleFrame.midY + height / 2 - LauncherStyle.verticalOffset, visibleFrame.minY + height - padding),
                visibleFrame.maxY + padding
            )
            setFrameOrigin(NSPoint(x: visibleFrame.midX - frame.width / 2, y: top - frame.height))
        }

        makeKeyAndOrderFront(nil)
    }
}
