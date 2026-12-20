import AppKit
import SwiftUI

/// 選択中のクリップボード履歴の全文を、一覧の横に表示するポップアップ。
/// キー入力やクリックは受け取らず、表示するだけ（操作は一覧のパネルで行う）。
final class ClipboardDetailPanel {
    static let width: CGFloat = 400
    /// 一覧の見えている端と、ポップアップの見えている端の間隔。
    private static let gap: CGFloat = 8

    private var panel: NSPanel?
    private var hostingView: NSHostingView<ClipboardDetailView>?

    /// - Parameters:
    ///   - rowFrame: 選択中の行の位置（一覧のパネル内、左上原点）
    func show(item: ClipboardItem, beside listPanel: NSPanel, rowFrame: CGRect) {
        let listBounds = listPanel.contentView?.bounds ?? .zero
        // 一覧の見えている範囲（外側の余白と内側の余白を除く）から行が外れていたら隠す
        let visibleList = listBounds.insetBy(dx: 0, dy: LauncherStyle.outerPadding + LauncherStyle.listPadding)
        guard rowFrame.midY >= visibleList.minY, rowFrame.midY <= visibleList.maxY else {
            hide()
            return
        }

        let rootView = ClipboardDetailView(item: item)
        let panel = panel ?? makePanel(rootView: rootView)
        hostingView?.rootView = rootView
        panel.setContentSize(hostingView?.fittingSize ?? .zero)

        let screenFrame = listPanel.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? .zero
        let padding = LauncherStyle.outerPadding
        let size = panel.frame.size

        // 一覧の右に出す。右に入らなければ左に出す
        var x = listPanel.frame.maxX - padding - padding + Self.gap
        if x + size.width - padding > screenFrame.maxX {
            x = listPanel.frame.minX + padding + padding - Self.gap - size.width
        }

        // ポップアップの上端を、選択中の行の上端にそろえる（画面からはみ出す分はずらす）
        let rowTop = listPanel.frame.maxY - rowFrame.minY
        var y = rowTop + padding - size.height
        y = min(max(y, screenFrame.minY - padding), screenFrame.maxY + padding - size.height)

        panel.setFrameOrigin(NSPoint(x: x, y: y))
        if panel.parent == nil {
            listPanel.addChildWindow(panel, ordered: .above)
        }
        panel.orderFront(nil)
    }

    func hide() {
        guard let panel else { return }
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
    }

    private func makePanel(rootView: ClipboardDetailView) -> NSPanel {
        let hostingView = NSHostingView(rootView: rootView)
        let panel = NSPanel(
            contentRect: .zero,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.contentView = hostingView
        self.panel = panel
        self.hostingView = hostingView
        return panel
    }
}

struct ClipboardDetailView: View {
    let item: ClipboardItem

    /// 表示するのは先頭のこの文字数まで（長すぎる履歴で表示が重くならないように）。
    private static let maxDisplayLength = 3000
    private static let maxLines = 18

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: String(item.text.prefix(Self.maxDisplayLength)))
                .font(.title3)
                .lineLimit(Self.maxLines)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            HStack(spacing: 8) {
                Text(verbatim: item.date.formatted(.relative(presentation: .numeric)))
                Spacer(minLength: 8)
                Text("\(item.text.count) characters")
            }
            .font(.callout)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .padding(16)
        .frame(width: ClipboardDetailPanel.width)
        .launcherBackground()
        .accessibilityElement(children: .combine)
    }
}
