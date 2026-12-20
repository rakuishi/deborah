import SwiftUI

/// ランチャーの検索欄（左のアイコンと入力欄）。検索ランチャーとクリップボード履歴で同じ形にする。
struct LauncherSearchBar<Field: View>: View {
    let systemImage: String
    @ViewBuilder let field: Field

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.title.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(width: LauncherStyle.iconSize)
                .accessibilityHidden(true)
            field
        }
        .padding(.horizontal, LauncherStyle.searchBarHorizontalPadding)
        .frame(height: LauncherStyle.searchBarHeight)
    }
}
