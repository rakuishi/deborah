import AppKit
import SwiftUI

/// クリップボード履歴ランチャーの中身（検索欄と一覧）。操作は ClipboardLauncher が受け持つ。
struct ClipboardLauncherView: View {
    @Bindable var model: ClipboardLauncherModel
    let onSubmit: () -> Void
    let onCancel: () -> Void
    let onSelect: (Int) -> Void
    /// 選択中の行の位置（パネル内、左上原点）。見えていないときは nil。
    let onSelectedRowFrameChange: (CGRect?) -> Void
    /// 絞り込みなどで中身の高さが変わったとき。
    let onContentSizeChange: () -> Void

    /// 一度に見える行数。これより多いときはスクロールする。
    static let visibleRowCount = 10
    static let rowHeight: CGFloat = 56
    static let rowSpacing: CGFloat = 2

    /// 一覧の見えている範囲（パネル内、左上原点）。選択中の行が検索欄の下に隠れたら、ポップアップを出さないために使う。
    @State private var listFrame: CGRect = .zero
    @State private var rowFrame: CGRect?

    private var listHeight: CGFloat {
        let rows = CGFloat(min(model.filteredItems.count, Self.visibleRowCount))
        return rows * Self.rowHeight + max(rows - 1, 0) * Self.rowSpacing
    }

    var body: some View {
        VStack(spacing: 0) {
            searchBar
            Divider()
            Group {
                if model.isAccessDenied {
                    message("Allow Deborah to paste from other apps in System Settings > Privacy & Security.")
                } else if model.items.isEmpty {
                    message("No Clipboard History")
                } else if model.filteredItems.isEmpty {
                    message("No Matching Items")
                } else {
                    list
                }
            }
            .padding(LauncherStyle.listPadding)
        }
        .frame(width: LauncherStyle.width)
        .launcherBackground()
        .registersOpenSettings()
        .coordinateSpace(.named(Self.coordinateSpace))
        .onPreferenceChange(SelectedRowFrameKey.self) { frame in
            rowFrame = frame
            reportSelectedRowFrame()
        }
        .onChange(of: listFrame) {
            reportSelectedRowFrame()
        }
        .onChange(of: model.filteredItems.count) {
            // 中身の高さが変わってから、パネルの大きさを合わせる
            Task { onContentSizeChange() }
        }
    }

    // onGeometryChange の閉包（どのスレッドからも呼ばれうる）からも参照するため、nonisolated にする
    nonisolated static let coordinateSpace = "ClipboardLauncher"

    private var searchBar: some View {
        LauncherSearchBar(systemImage: "list.clipboard") {
            LauncherTextField(
                text: $model.query,
                placeholder: String(localized: "Search Clipboard History"),
                focusRequest: model.focusRequest,
                onSubmit: onSubmit,
                onCancel: onCancel,
                onMoveUp: { model.moveSelection(by: -1) },
                onMoveDown: { model.moveSelection(by: 1) }
            )
        }
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: Self.rowSpacing) {
                    ForEach(Array(model.filteredItems.enumerated()), id: \.element.id) { index, item in
                        ClipboardRow(item: item, index: index, isSelected: index == model.selectedIndex)
                            .id(item.id)
                            .onTapGesture {
                                onSelect(index)
                            }
                    }
                }
            }
            .scrollIndicators(.automatic)
            .frame(height: listHeight)
            .onGeometryChange(for: CGRect.self) { geometry in
                geometry.frame(in: .named(Self.coordinateSpace))
            } action: { frame in
                listFrame = frame
            }
            .onChange(of: model.selectedIndex) { _, index in
                let items = model.filteredItems
                guard items.indices.contains(index) else { return }
                // 選択した行が見えるところまでだけスクロールする
                proxy.scrollTo(items[index].id)
            }
        }
    }

    /// 選択中の行が一覧の見えている範囲にあるときだけ、その位置を伝える。
    private func reportSelectedRowFrame() {
        guard let rowFrame, rowFrame.midY >= listFrame.minY, rowFrame.midY <= listFrame.maxY else {
            onSelectedRowFrameChange(nil)
            return
        }
        onSelectedRowFrameChange(rowFrame)
    }

    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.title)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
    }
}

/// 選択中の行の位置を、パネルに伝える。
private struct SelectedRowFrameKey: PreferenceKey {
    static let defaultValue: CGRect? = nil

    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) {
        value = value ?? nextValue()
    }
}

private struct ClipboardRow: View {
    let item: ClipboardItem
    let index: Int
    let isSelected: Bool

    /// 1 行に収まるよう、改行や連続する空白をまとめる。
    private var singleLineText: String {
        item.text
            .prefix(300)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    /// ⌘1〜⌘9、⌘0 で選べるのは先頭の 10 件だけ。
    private var shortcutLabel: String {
        switch index {
        case 0..<9: "⌘\(index + 1)"
        case 9: "⌘0"
        default: ""
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(verbatim: shortcutLabel)
                .font(.title2)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 40, alignment: .leading)
            appIcon
                .frame(width: LauncherStyle.iconSize, height: LauncherStyle.iconSize)
            Text(verbatim: singleLineText)
                .font(.title)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(height: ClipboardLauncherView.rowHeight)
        .background {
            if isSelected {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.accentColor.opacity(0.25))
                    .background {
                        GeometryReader { geometry in
                            Color.clear.preference(
                                key: SelectedRowFrameKey.self,
                                value: geometry.frame(in: .named(ClipboardLauncherView.coordinateSpace))
                            )
                        }
                    }
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var appIcon: some View {
        if let bundleIdentifier = item.sourceBundleIdentifier,
           let url = NSWorkspace.shared.appURL(for: bundleIdentifier) {
            Image(nsImage: NSWorkspace.shared.appIcon(at: url))
                .resizable()
        } else {
            Image(systemName: "list.clipboard")
                .foregroundStyle(.secondary)
        }
    }
}
