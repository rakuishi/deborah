import AppKit
import Observation
import SwiftUI

/// クリップボード履歴ランチャー。新しい順に最大 100 件を一覧にし（10 件分の高さでスクロール）、
/// 選んだ履歴をクリップボードに書き戻して、前面のアプリに貼り付ける。
/// 上の検索欄に入力すると、その文字を含む履歴だけに絞り込む。
/// 選択中の履歴は、右の詳細ペインに全文と記録日時・文字数を表示する。
final class ClipboardLauncher {
    private let history: ClipboardHistory
    private let monitor: ClipboardMonitor
    private let model = ClipboardLauncherModel()
    private var panel: LauncherPanel?

    init(history: ClipboardHistory, monitor: ClipboardMonitor) {
        self.history = history
        self.monitor = monitor
    }

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    func toggle() {
        if isVisible {
            close()
        } else {
            show()
        }
    }

    func show() {
        // 直前のコピーがまだ記録されていなければ、ここで記録する
        monitor.check()
        history.removeExpired()
        model.isAccessDenied = NSPasteboard.general.accessBehavior == .alwaysDeny
        // 開いたときの履歴を写しておく。開いている間に記録されたものは表示中の一覧に出さず、次に開いたときに反映する
        model.items = Array(history.validItems().prefix(ClipboardHistory.maxCount))
        // 開くたびに検索欄を空にして、全件から始める
        model.query = ""
        model.selectedIndex = 0
        model.focusRequest += 1

        let panel = panel ?? makePanel()
        self.panel = panel
        panel.showOnActiveScreen()
    }

    func close() {
        panel?.orderOut(nil)
    }

    private func makePanel() -> LauncherPanel {
        let rootView = ClipboardLauncherView(
            model: model,
            onSubmit: { [weak self] in self?.submit() },
            onCancel: { [weak self] in self?.cancel() },
            onSelect: { [weak self] index in self?.select(index) }
        )
        let panel = LauncherPanel(contentView: NSHostingView(rootView: rootView)) { [weak self] in self?.close() }
        panel.onCancel = { [weak self] in self?.cancel() }
        panel.onKeyEquivalent = { [weak self] event in
            self?.handleKeyEquivalent(event) ?? false
        }
        return panel
    }

    private func submit() {
        select(model.selectedIndex)
    }

    /// Esc：検索欄に文字があれば消し、空なら閉じる。
    private func cancel() {
        if model.query.isEmpty {
            close()
        } else {
            model.query = ""
        }
    }

    private func select(_ index: Int) {
        let items = model.filteredItems
        guard items.indices.contains(index) else { return }
        monitor.writeBack(items[index])
        close()
        AutoPaster.paste()
    }

    /// ⌘1〜⌘9 で 1〜9 件目、⌘0 で 10 件目を選ぶ（数字だけのキーは検索に使う）。
    private func handleKeyEquivalent(_ event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        guard modifiers == .command,
              let character = event.charactersIgnoringModifiers?.first,
              let digit = character.wholeNumberValue
        else { return false }
        select(digit == 0 ? 9 : digit - 1)
        return true
    }
}

@Observable
final class ClipboardLauncherModel {
    var items: [ClipboardItem] = [] {
        didSet { updateFilteredItems() }
    }
    var query = "" {
        didSet {
            guard query != oldValue else { return }
            updateFilteredItems()
        }
    }
    /// 絞り込んだ一覧の中で選んでいる位置。
    var selectedIndex = 0
    var focusRequest = 0
    var isAccessDenied = false
    /// 検索欄の文字を含む履歴。履歴の本文は長いことがあるため、入力が変わったときだけ計算して持っておく。
    private(set) var filteredItems: [ClipboardItem] = []

    /// 詳細ペインに出す履歴。
    var selectedItem: ClipboardItem? {
        filteredItems.indices.contains(selectedIndex) ? filteredItems[selectedIndex] : nil
    }

    func moveSelection(by offset: Int) {
        guard !filteredItems.isEmpty else { return }
        selectedIndex = min(max(selectedIndex + offset, 0), filteredItems.count - 1)
    }

    private func updateFilteredItems() {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        // 大文字と小文字、全角と半角、濁点の有無などを区別せずに探す
        filteredItems = keyword.isEmpty ? items : items.filter { $0.text.localizedStandardContains(keyword) }
        selectedIndex = 0
    }
}
