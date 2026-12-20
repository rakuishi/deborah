import AppKit

/// メニューバーのアイコン。太い六角形（ハニカム）の枠から、右上の辺を 1 本まるごと抜いて「d」に見せる。
/// 抜いた部分の右側が d の縦棒、枠の残りが d の丸い部分になる（小さく表示しても開いているのがわかるように、大きく抜く）。
/// テンプレート画像にして、メニューバーの明るさや選択状態に合わせて macOS に色を付けてもらう。
/// アプリアイコン用の SVG（design/）も、この図形から design/generate_mark.swift で書き出す。
enum MenuBarIcon {
    /// メニューバーのアイコンの標準的な大きさ（pt）。
    static let size = NSSize(width: 18, height: 18)

    static func image() -> NSImage {
        let image = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setFill()
            path(in: rect).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Deborah"
        return image
    }

    // 形は 1024 × 1024・y 下向きの設計値で決め、描くときに rect に合わせて縮める
    private static let center = NSPoint(x: 512, y: 512)
    private static let outerRadius: CGFloat = 480
    /// 内側の穴（六角形）の半径。外側と中心をそろえる。
    private static let innerRadius: CGFloat = 236
    private static let outerCornerRadius: CGFloat = 190
    private static let innerCornerRadius: CGFloat = 110
    /// 抜いた部分の切り口の角。
    private static let slitCornerRadius: CGFloat = 70

    static func path(in rect: NSRect) -> NSBezierPath {
        // 外側の六角形が高さいっぱい（0.94）に入るように縮める
        let scale = rect.height * 0.94 / (outerRadius * 2)
        func convert(_ point: NSPoint) -> NSPoint {
            NSPoint(x: rect.midX + (point.x - center.x) * scale, y: rect.midY - (point.y - center.y) * scale)
        }
        let path = NSBezierPath()
        path.appendRoundedPolygon(
            outline().map { (convert($0.point), $0.cornerRadius * scale) }
        )
        return path
    }

    /// 上の頂点から時計回りに 6 点（y 下向き）。
    private static func hexagon(radius: CGFloat) -> [NSPoint] {
        (0..<6).map { index in
            let angle = CGFloat.pi / 2 - CGFloat(index) * .pi / 3
            return NSPoint(x: center.x + radius * cos(angle), y: center.y - radius * sin(angle))
        }
    }

    /// 上の頂点から右上の頂点へ向かう辺の上で、x が指定した値になる点。
    private static func pointOnUpperRightEdge(of hexagon: [NSPoint], x: CGFloat) -> NSPoint {
        let top = hexagon[0]
        let upperRight = hexagon[1]
        let t = (x - top.x) / (upperRight.x - top.x)
        return NSPoint(x: x, y: top.y + (upperRight.y - top.y) * t)
    }

    /// 右上の辺を抜いて開いた枠を、1 本の輪郭として一周する。
    /// 抜く範囲は、左端が上の頂点（外側から内側へ縦に切る）、右端が内側の穴の右の辺（縦棒の左端）。
    /// 外側を時計回りに回って上の頂点から縦に下り、内側を反時計回りに回って、縦棒の左の辺を上って戻る。
    private static func outline() -> [(point: NSPoint, cornerRadius: CGFloat)] {
        let outer = hexagon(radius: outerRadius)
        let inner = hexagon(radius: innerRadius)
        let stemLeft = inner[1].x
        return [
            (pointOnUpperRightEdge(of: outer, x: stemLeft), slitCornerRadius),
            (outer[1], outerCornerRadius),
            (outer[2], outerCornerRadius),
            (outer[3], outerCornerRadius),
            (outer[4], outerCornerRadius),
            (outer[5], outerCornerRadius),
            (outer[0], slitCornerRadius),
            (inner[0], slitCornerRadius),
            (inner[5], innerCornerRadius),
            (inner[4], innerCornerRadius),
            (inner[3], innerCornerRadius),
            (inner[2], innerCornerRadius),
        ]
    }
}

private extension NSBezierPath {
    /// 角を丸めた多角形を足す。各角は、隣り合う 2 辺に接する円弧にする。
    func appendRoundedPolygon(_ corners: [(point: NSPoint, cornerRadius: CGFloat)]) {
        guard corners.count >= 3 else { return }
        let points = corners.map(\.point)
        let last = points[points.count - 1]
        let first = points[0]
        // 最後の辺の中点から始めると、すべての角を同じ方法で丸められる
        move(to: NSPoint(x: (last.x + first.x) / 2, y: (last.y + first.y) / 2))
        for index in points.indices {
            let corner = points[index]
            let next = points[(index + 1) % points.count]
            appendArc(from: corner, to: next, radius: corners[index].cornerRadius)
        }
        close()
    }
}
