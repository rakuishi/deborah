import AppKit
import SwiftUI

/// クリップボード履歴ランチャーの中身（上に検索欄、下の左に一覧、右に詳細ペイン）。
/// 絞り込みで件数が変わっても、パネルの大きさは変えない。操作は ClipboardLauncher が受け持つ。
struct ClipboardLauncherView: View {
    @Bindable var model: ClipboardLauncherModel
    let onSubmit: () -> Void
    let onCancel: () -> Void
    let onSelect: (Int) -> Void

    /// 一度に見える行数。これより多いときはスクロールする。
    static let visibleRowCount = 10
    static let rowHeight: CGFloat = 36
    static let rowSpacing: CGFloat = 1

    /// 一覧と詳細ペインを 4:6 にする。
    private static let listWidth = LauncherStyle.width * 0.4

    private static let listHeight = CGFloat(visibleRowCount) * rowHeight + CGFloat(visibleRowCount - 1) * rowSpacing
    /// 検索欄の下（一覧と詳細ペイン）の高さ。
    private static let contentHeight = listHeight + LauncherStyle.listPadding * 2

    /// パネルの高さ。検索ランチャーも含めて、表示する位置の基準にする。
    static var panelHeight: CGFloat {
        // 1 は検索欄の下の区切り線
        LauncherStyle.searchBarHeight + 1 + contentHeight + LauncherStyle.outerPadding * 2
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
                    columns
                }
            }
            .frame(height: Self.contentHeight, alignment: .top)
        }
        .frame(width: LauncherStyle.width)
        .launcherBackground()
        .registersOpenSettings()
    }

    private var columns: some View {
        HStack(spacing: 0) {
            list
                .padding(LauncherStyle.listPadding)
                .frame(width: Self.listWidth)
            Divider()
            if let item = model.selectedItem {
                ClipboardDetailView(item: item)
            }
        }
    }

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
                        ClipboardRow(item: item, isSelected: index == model.selectedIndex)
                            .id(item.id)
                            .onTapGesture {
                                onSelect(index)
                            }
                    }
                }
            }
            .scrollIndicators(.automatic)
            .onChange(of: model.selectedIndex) { _, index in
                let items = model.filteredItems
                guard items.indices.contains(index) else { return }
                // 選択した行が見えるところまでだけスクロールする
                proxy.scrollTo(items[index].id)
            }
        }
    }

    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.title)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
    }
}

private struct ClipboardRow: View {
    let item: ClipboardItem
    let isSelected: Bool

    private static let iconSize: CGFloat = 20

    /// 1 行に収まるよう、改行や連続する空白をまとめる。
    private var singleLineText: String {
        item.text
            .prefix(300)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    var body: some View {
        HStack(spacing: 8) {
            appIcon
                .frame(width: Self.iconSize, height: Self.iconSize)
            Text(verbatim: singleLineText)
                .font(.title3)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .frame(height: ClipboardLauncherView.rowHeight)
        .background {
            if isSelected {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.accentColor.opacity(0.25))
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
