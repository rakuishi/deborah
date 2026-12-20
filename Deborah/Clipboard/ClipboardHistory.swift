import Foundation
import Observation

/// クリップボード履歴の 1 件。
struct ClipboardItem: Identifiable, Equatable {
    let id = UUID()
    let text: String
    var date: Date
    let sourceBundleIdentifier: String?
}

/// クリップボード履歴。メモリ上だけに持ち、ディスクには保存しない。
@Observable
final class ClipboardHistory {
    static let maxCount = 100
    static let lifetime: TimeInterval = 24 * 60 * 60

    private(set) var items: [ClipboardItem] = []

    /// 24 時間を過ぎていない履歴を新しい順に返す。
    func validItems(now: Date = .now) -> [ClipboardItem] {
        items.filter { now.timeIntervalSince($0.date) < Self.lifetime }
    }

    /// 新しく記録する。同じ内容がすでにあれば、重複させずに先頭へ移動する。
    func record(text: String, sourceBundleIdentifier: String?, now: Date = .now) {
        removeExpired(now: now)
        if let index = items.firstIndex(where: { $0.text == text }) {
            var item = items.remove(at: index)
            item.date = now
            items.insert(item, at: 0)
            return
        }
        let item = ClipboardItem(
            text: text,
            date: now,
            sourceBundleIdentifier: sourceBundleIdentifier
        )
        items.insert(item, at: 0)
        if items.count > Self.maxCount {
            items.removeLast(items.count - Self.maxCount)
        }
    }

    /// 書き戻した履歴を先頭へ移動する。新しい記録としては扱わない。
    func moveToFront(_ item: ClipboardItem, now: Date = .now) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        var item = items.remove(at: index)
        item.date = now
        items.insert(item, at: 0)
    }

    func removeExpired(now: Date = .now) {
        items.removeAll { now.timeIntervalSince($0.date) >= Self.lifetime }
    }

    func clear() {
        items.removeAll()
    }
}
