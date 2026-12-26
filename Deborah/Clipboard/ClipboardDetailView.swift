import SwiftUI

/// 詳細ペイン。選択中の履歴の全文と、記録日時・文字数を表示する。
/// 画像ファイルは、画像があることを示すアイコンとファイル名を表示する。
struct ClipboardDetailView: View {
    let item: ClipboardItem

    private static let padding: CGFloat = 16
    /// 右下に浮かせる情報の高さと、パネルの端からの余白。
    private static let infoHeight: CGFloat = 22
    private static let infoMargin: CGFloat = 10

    var body: some View {
        Group {
            if item.isImageFile {
                imageFile
            } else {
                fullText
            }
        }
        .overlay(alignment: .bottomTrailing) {
            info
                .padding(Self.infoMargin)
        }
        // 別の履歴に替えたら、先頭から表示する
        .id(item.id)
    }

    private var imageFile: some View {
        VStack(spacing: 12) {
            Image(systemName: "photo")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
                .accessibilityLabel("Image")
            Text(verbatim: item.text)
                .font(.title3)
                .multilineTextAlignment(.center)
                .lineLimit(5)
                .truncationMode(.middle)
        }
        .padding(.horizontal, Self.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // 右下の情報の分を除いた範囲の中央に置く。ペイン全体の中央だと、下に寄って見える
        .padding(.bottom, Self.infoHeight + Self.infoMargin)
    }

    private var fullText: some View {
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

    /// 記録日時と文字数（画像ファイルは記録日時だけ）。本文の上に Liquid Glass で浮かせる。
    private var info: some View {
        Text(verbatim: item.isImageFile ? relativeDate : "\(relativeDate), \(characterCount)")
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
