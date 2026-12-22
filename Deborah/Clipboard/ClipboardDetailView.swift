import SwiftUI

/// 詳細ペイン。選択中の履歴の全文と、記録日時・文字数を表示する。
struct ClipboardDetailView: View {
    let item: ClipboardItem

    private static let padding: CGFloat = 16
    /// 右下に浮かせる情報の高さと、パネルの端からの余白。
    private static let infoHeight: CGFloat = 22
    private static let infoMargin: CGFloat = 10

    var body: some View {
        ScrollView(.vertical) {
            // とても長い履歴でも重くならないよう、分割して見えている部分だけを組む
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(Array(Self.chunks(of: item.text).enumerated()), id: \.offset) { _, chunk in
                    Text(verbatim: chunk)
                        .font(.title2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(Self.padding)
        }
        // 末尾の行とスクロールバーが、右下の情報に隠れないようにする
        .contentMargins(.bottom, Self.infoHeight + Self.infoMargin, for: .automatic)
        .overlay(alignment: .bottomTrailing) {
            info
                .padding(Self.infoMargin)
        }
        // 別の履歴に替えたら、先頭から表示する
        .id(item.id)
    }

    /// 改行の位置で、およそ maxLength 文字ごとに分ける。1 行がそれより長いときは行の途中でも分ける。
    private static func chunks(of text: String, maxLength: Int = 2000) -> [String] {
        var chunks: [String] = []
        var start = text.startIndex
        while start < text.endIndex {
            guard let limit = text.index(start, offsetBy: maxLength, limitedBy: text.endIndex), limit < text.endIndex else {
                chunks.append(String(text[start...]))
                break
            }
            if let newline = text[start..<limit].lastIndex(where: \.isNewline), newline > start {
                chunks.append(String(text[start..<newline]))
                start = text.index(after: newline)
            } else {
                chunks.append(String(text[start..<limit]))
                start = limit
            }
        }
        return chunks
    }

    /// 記録日時と文字数。本文の上に Liquid Glass で浮かせる。
    private var info: some View {
        Text(verbatim: "\(relativeDate), \(characterCount)")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .padding(.horizontal, 9)
            .frame(height: Self.infoHeight)
            .glassEffect(.regular, in: .capsule)
            // この上でも本文をスクロールできるようにする
            .allowsHitTesting(false)
    }

    private var relativeDate: String {
        // 0 秒に丸められる間は「0 秒後」と整形されるので、自前の文言にする
        guard Date.now.timeIntervalSince(item.date) >= 0.5 else {
            return String(localized: "0 seconds ago")
        }
        return item.date.formatted(.relative(presentation: .numeric))
    }

    private var characterCount: String {
        String(localized: "\(item.text.count) characters")
    }
}
