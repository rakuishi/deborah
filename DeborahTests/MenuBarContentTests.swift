import AppKit
import SwiftUI
import Testing

struct MenuBarContentTests {
    private func menu(_ hotKeys: AppSettings.LauncherHotKeys) -> NSMenu {
        let menu = NSHostingMenu(rootView: MenuBarContent(hotKeys: hotKeys, onPerform: { _ in }))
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

    @Test func convertsSpecialKeys() {
        #expect(HotKey(keyCode: 123, modifiers: .control).keyboardShortcut?.key == .leftArrow)
        #expect(HotKey(keyCode: 111, modifiers: []).keyboardShortcut?.key == KeyEquivalent("\u{F70F}")) // F12
        #expect(HotKey(keyCode: 104, modifiers: .control).keyboardShortcut == nil) // かな
    }
}
