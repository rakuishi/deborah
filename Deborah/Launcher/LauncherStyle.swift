import AppKit
import SwiftUI

/// 検索ランチャーとクリップボード履歴ランチャーで共通の見た目。
enum LauncherStyle {
    static let width: CGFloat = 760
    /// 表示する位置を、画面の中央からどれだけ下げるか。
    static let verticalOffset: CGFloat = 40
    static let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)

    /// Liquid Glass の下に敷く背景の不透明度。
    /// Liquid Glass だけだと後ろが透けて文字が読みにくいため、ウインドウの背景色を重ねて透明度を下げる。
    static let backgroundOpacity: Double = 0.7

    /// パネルの端で Liquid Glass の影が切れないようにとる余白。
    static let outerPadding: CGFloat = 24

    /// 検索欄の高さと、左右の余白。
    static let searchBarHeight: CGFloat = 72
    static let searchBarHorizontalPadding: CGFloat = 24
    /// 検索欄の左のアイコンと、アプリのアイコンの大きさ。
    static let iconSize: CGFloat = 28
    /// クリップボード履歴の一覧のまわりの余白。
    static let listPadding: CGFloat = 8
}

extension View {
    /// ランチャー共通の背景（角丸、透明度を下げた Liquid Glass、外側の余白）を付ける。
    func launcherBackground() -> some View {
        modifier(LauncherBackground())
    }
}

private struct LauncherBackground: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .background(
                // 「透明度を下げる」が有効なときは、Liquid Glass を使わず不透明な背景にする
                Color(nsColor: .windowBackgroundColor).opacity(reduceTransparency ? 1 : LauncherStyle.backgroundOpacity),
                in: LauncherStyle.shape
            )
            .glassEffect(reduceTransparency ? .identity : .regular, in: LauncherStyle.shape)
            .padding(LauncherStyle.outerPadding)
    }
}
