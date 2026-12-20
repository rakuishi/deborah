// Deborah のロゴの SVG を、メニューバーのアイコン（Deborah/App/MenuBarIcon.swift）と同じ図形から書き出す。
// アイコンの形を変えたら、これで SVG も作り直す。
//
// 使い方（リポジトリのルートで）：
//   swiftc -default-isolation MainActor -o /tmp/generate_mark Deborah/App/MenuBarIcon.swift design/generate_mark.swift
//   /tmp/generate_mark 色 [ロゴの高さの割合] [背景色]
//
//   ロゴだけ（キャンバスいっぱい）：
//     /tmp/generate_mark "#3A2606" > design/deborah-mark.svg
//     /tmp/generate_mark "#FFFFFF" > design/deborah-mark-white.svg
//   アプリアイコンの前景レイヤー（Icon Composer に読み込む。背景は Icon Composer で単色を指定する）。
//   アプリアイコンは、メニューバーより角の丸みが控えめ（外側 100・内側 56・切り口 32）。
//   書き出すときは、MenuBarIcon.swift の 3 つの CornerRadius を一時的にこの値にする。
//   書き出したら Deborah/AppIcon.icon/Assets/ にも写す：
//     /tmp/generate_mark "#3A2606" 0.62 > design/deborah-icon.svg
//   見た目の確認用（角丸の背景付き。Icon Composer には読み込まない）：
//     /tmp/generate_mark "#3A2606" 0.62 "#F5B324" > design/deborah-icon-preview.svg

import AppKit

@main
struct GenerateMark {
    static func main() {
        let arguments = Array(CommandLine.arguments.dropFirst())
        let color = arguments.first ?? "#000000"
        // ロゴ（六角形）の高さが、キャンバスの高さに占める割合
        let heightRatio = arguments.count > 1 ? CGFloat(Double(arguments[1]) ?? 0.94) : 0.94
        let background = arguments.count > 2 ? arguments[2] : nil
        let size: CGFloat = 1024

        // MenuBarIcon は、渡した四角の高さの 0.94 倍で六角形を描くので、その分を戻して中央に置く
        let side = size * heightRatio / 0.94
        let rect = NSRect(x: (size - side) / 2, y: (size - side) / 2, width: side, height: side)
        let path = MenuBarIcon.path(in: rect)

        // AppKit は y が上向き、SVG は下向きなので、上下を反転して書き出す
        func format(_ point: NSPoint) -> String {
            String(format: "%.2f %.2f", point.x, size - point.y)
        }
        var commands: [String] = []
        var points = [NSPoint](repeating: .zero, count: 3)
        for index in 0..<path.elementCount {
            switch path.element(at: index, associatedPoints: &points) {
            case .moveTo:
                commands.append("M" + format(points[0]))
            case .lineTo:
                commands.append("L" + format(points[0]))
            case .cubicCurveTo:
                commands.append("C" + [points[0], points[1], points[2]].map(format).joined(separator: " "))
            case .quadraticCurveTo:
                commands.append("Q" + [points[0], points[1]].map(format).joined(separator: " "))
            case .closePath:
                commands.append("Z")
            @unknown default:
                break
            }
        }

        // 確認用の背景は、macOS がかぶせる角丸の形に近い角丸の四角にする
        let backgroundElement = background.map {
            "\n  <rect width=\"1024\" height=\"1024\" rx=\"230\" fill=\"\($0)\"/>"
        } ?? ""
        print("""
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">\(backgroundElement)
          <path fill="\(color)" d="\(commands.joined())"/>
        </svg>
        """)
    }
}
