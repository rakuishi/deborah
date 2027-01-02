import AppKit
import SwiftUI
import Testing

struct MenuBarContentTests {
    private func menu(
        _ hotKeys: AppSettings.LauncherHotKeys = AppSettings.default.hotkeys,
        history: ClipboardHistory = ClipboardHistory()
    ) -> NSMenu {
        let menu = NSHostingMenu(rootView: MenuBarContent(hotKeys: hotKeys, history: history, onPerform: { _ in }))
        menu.update()
        return menu
    }

    @Test func showsLauncherShortcuts() throws {
        var hotKeys = AppSettings.default.hotkeys
        hotKeys.clipboardLauncher = HotKey(keyCode: 9, modifiers: [.command, .shift])
        let menu = menu(hotKeys)

        let search = try #require(menu.item(withTitle: "Toggle Deborah"))
        #expect(search.keyEquivalent == " ")
        #expect(search.keyEquivalentModifierMask == .option)

        let clipboard = try #require(menu.item(withTitle: "Open Clipboard History"))
        #expect(clipboard.keyEquivalent.lowercased() == "v")
        #expect(clipboard.keyEquivalentModifierMask == [.command, .shift])
    }

    @Test func showsNoShortcutWhenUnassigned() throws {
        var hotKeys = AppSettings.default.hotkeys
        hotKeys.searchLauncher = nil
        #expect(try #require(menu(hotKeys).item(withTitle: "Toggle Deborah")).keyEquivalent.isEmpty)
    }

    @Test func clearsHistory() throws {
        let history = ClipboardHistory()
        history.record(text: "a", sourceBundleIdentifier: nil)
        let menu = menu(history: history)
        let index = menu.indexOfItem(withTitle: "Clear Clipboard History")
        try #require(index >= 0)
        #expect(menu.item(at: index)?.isEnabled == true)

        // テストにはアプリ本体がなく、NSApplication を用意しないとメニューの操作が届かない
        _ = NSApplication.shared
        menu.performActionForItem(at: index)
        #expect(history.items.isEmpty)
    }

    @Test func disablesClearHistoryWhenEmpty() throws {
        #expect(try #require(menu().item(withTitle: "Clear Clipboard History")).isEnabled == false)
    }

    @Test func convertsSpecialKeys() {
        #expect(HotKey(keyCode: 123, modifiers: .control).keyboardShortcut?.key == .leftArrow)
        #expect(HotKey(keyCode: 111, modifiers: []).keyboardShortcut?.key == KeyEquivalent("\u{F70F}")) // F12
        #expect(HotKey(keyCode: 104, modifiers: .control).keyboardShortcut == nil) // かな
    }
}
