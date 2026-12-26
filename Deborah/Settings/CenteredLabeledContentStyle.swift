import SwiftUI

/// 設定画面の行。名前（と説明）を左、ボタンなどを右に置き、縦の中央をそろえる。
/// フォームの標準の行は文字のベースラインでそろえるため、ボタンが区切り線の間の中央より上に寄る。
struct CenteredLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Group(subviews: configuration.label) { subviews in
                    subviews.first
                    // 2 つ目からは説明として、標準の行と同じく小さく薄い文字にする
                    ForEach(subviews.dropFirst()) { subview in
                        subview
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            configuration.content
        }
    }
}

extension LabeledContentStyle where Self == CenteredLabeledContentStyle {
    static var centered: Self { Self() }
}
