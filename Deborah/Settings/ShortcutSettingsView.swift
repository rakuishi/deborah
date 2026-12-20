import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ShortcutSettingsView: View {
    @Environment(SettingsStore.self) private var store
    @Environment(HotKeyCenter.self) private var center
    @State private var selectedAppID: UUID?
    /// アプリごとの記録モードの要求。値が変わると、その行の入力欄が記録モードに入る。
    @State private var recordRequests: [UUID: Int] = [:]
    @State private var isConfirmingRestore = false

    var body: some View {
        @Bindable var store = store
        let duplicates = HotKeyController.duplicateActions(in: store.settings)

        func warning(for action: HotKeyAction) -> LocalizedStringKey? {
            if duplicates.contains(action) {
                return "Used by another item."
            }
            if center.failedActions.contains(action) {
                return "Couldn't register. Another app may be using it."
            }
            return nil
        }

        return Form {
            Section("Launchers") {
                ShortcutRow(
                    title: "Search Launcher",
                    hotKey: $store.settings.hotkeys.searchLauncher,
                    warning: warning(for: .searchLauncher)
                )
                ShortcutRow(
                    title: "Clipboard History Launcher",
                    hotKey: $store.settings.hotkeys.clipboardLauncher,
                    warning: warning(for: .clipboardLauncher)
                )
            }

            Section("Window Management") {
                ShortcutRow(
                    title: "Left Half",
                    hotKey: $store.settings.hotkeys.windowLeft,
                    warning: warning(for: .windowLeft)
                )
                ShortcutRow(
                    title: "Right Half",
                    hotKey: $store.settings.hotkeys.windowRight,
                    warning: warning(for: .windowRight)
                )
                ShortcutRow(
                    title: "Maximize",
                    hotKey: $store.settings.hotkeys.windowMaximize,
                    warning: warning(for: .windowMaximize)
                )
            }

            Section {
                ForEach($store.settings.apps) { $app in
                    AppShortcutRow(
                        app: $app,
                        warning: warning(for: .app(app.id)),
                        isSelected: selectedAppID == app.id,
                        recordRequest: recordRequests[app.id, default: 0]
                    )
                    .contentShape(Rectangle())
                    // ダブルクリックで記録モードに入る。1 回のクリックは選択（遅れないよう同時に受け取る）
                    .onTapGesture(count: 2) {
                        record(app.id)
                    }
                    .simultaneousGesture(TapGesture().onEnded {
                        // 選択中の行をもう一度クリックすると、選択を外す
                        selectedAppID = selectedAppID == app.id ? nil : app.id
                    })
                    .contextMenu {
                        Button("Remove") {
                            remove(app.id)
                        }
                    }
                }
                AddRemoveButtons(
                    canRemove: selectedAppID != nil,
                    onAdd: addApp,
                    onRemove: { selectedAppID.map(remove) }
                )
            } header: {
                Text("Apps")
            } footer: {
                // 設定を変えるたびに目に入らないよう、タブの一番下に置く（システム設定のキーボードショートカットと同じ）
                HStack {
                    Spacer()
                    Button("Restore Defaults…") {
                        isConfirmingRestore = true
                    }
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Restore Default Shortcuts?", isPresented: $isConfirmingRestore) {
            Button("Restore Defaults", role: .destructive, action: restoreDefaults)
        } message: {
            Text("All shortcuts and the app list will return to their initial state. Apps you added will be removed. This can’t be undone.")
        }
    }

    /// ランチャー・ウィンドウ操作のショートカットと、アプリの一覧を初期状態に戻す。
    private func restoreDefaults() {
        store.settings.hotkeys = AppSettings.default.hotkeys
        store.settings.apps = AppSettings.default.apps
        selectedAppID = nil
        recordRequests = [:]
    }

    private func record(_ id: UUID) {
        recordRequests[id, default: 0] += 1
        // ダブルクリックの 2 回目のクリックで選択が外れるため、そのあとで選択し直す
        DispatchQueue.main.async {
            selectedAppID = id
        }
    }

    private func remove(_ id: UUID) {
        store.settings.apps.removeAll { $0.id == id }
        recordRequests[id] = nil
        if selectedAppID == id {
            selectedAppID = nil
        }
    }

    /// ファイル選択画面で .app を選んで追加し、すぐ記録モードに入る。
    /// すでに登録されているアプリなら、その行を選ぶだけにする。
    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.directoryURL = URL(filePath: "/Applications")
        panel.prompt = String(localized: "Add")
        guard panel.runModal() == .OK,
              let url = panel.url,
              let bundleIdentifier = Bundle(url: url)?.bundleIdentifier
        else { return }

        if let existing = store.settings.apps.first(where: { $0.bundleIdentifier == bundleIdentifier }) {
            selectedAppID = existing.id
            return
        }

        let app = AppSettings.AppShortcut(
            id: UUID(),
            bundleIdentifier: bundleIdentifier,
            displayName: NSWorkspace.shared.appDisplayName(at: url),
            hotkey: nil
        )
        store.settings.apps.append(app)
        // 行が表示されてから記録モードに入る
        DispatchQueue.main.async {
            record(app.id)
        }
    }
}

/// macOS 標準の「＋／－」ボタン。
private struct AddRemoveButtons: View {
    let canRemove: Bool
    let onAdd: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onAdd) {
                Image(systemName: "plus")
                    .frame(width: 24, height: 20)
            }
            .help(Text("Add App…"))
            .accessibilityLabel(Text("Add App…"))
            Divider()
                .frame(height: 16)
            Button(action: onRemove) {
                Image(systemName: "minus")
                    .frame(width: 24, height: 20)
            }
            .disabled(!canRemove)
            .help(Text("Remove"))
            .accessibilityLabel(Text("Remove"))
        }
        .buttonStyle(.borderless)
    }
}

private struct ShortcutRow: View {
    let title: LocalizedStringKey
    @Binding var hotKey: HotKey?
    let warning: LocalizedStringKey?

    var body: some View {
        LabeledContent {
            ShortcutControl(hotKey: $hotKey, warning: warning)
        } label: {
            Text(title)
            if let warning {
                Text(warning)
            }
        }
    }
}

private struct AppShortcutRow: View {
    @Binding var app: AppSettings.AppShortcut
    let warning: LocalizedStringKey?
    let isSelected: Bool
    let recordRequest: Int

    var body: some View {
        let url = NSWorkspace.shared.appURL(for: app.bundleIdentifier)

        LabeledContent {
            ShortcutControl(hotKey: $app.hotkey, warning: warning, recordRequest: recordRequest)
        } label: {
            Label {
                Text(verbatim: url.map(NSWorkspace.shared.appDisplayName(at:)) ?? app.displayName)
                if url == nil {
                    Text("Not Installed")
                } else if let warning {
                    Text(warning)
                }
            } icon: {
                if let url {
                    Image(nsImage: NSWorkspace.shared.appIcon(at: url))
                        .resizable()
                        .frame(width: 20, height: 20)
                } else {
                    Image(systemName: "questionmark.app.dashed")
                }
            }
        }
        .opacity(url == nil ? 0.5 : 1)
        // フォームは行の中身を 1pt ほど上に寄せて置くため、ハイライトの中で上下の余白がずれて見える。
        // 中身だけを下げて、区切り線の間の中央にそろえる（offset は配置を変えないので、ハイライトは動かない）
        .offset(y: 1)
        // フォームの行には選択の表示がないため、行の背景を自分で塗る（行の余白まで広げる）
        .background {
            if isSelected {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.accentColor.opacity(0.2))
                    // 行の端と区切り線までの間隔が、上下左右で同じ（約 4pt）になるように広げる
                    .padding(-6)
            }
        }
    }
}

/// 警告アイコンと記録用の入力欄。
private struct ShortcutControl: View {
    @Binding var hotKey: HotKey?
    let warning: LocalizedStringKey?
    var recordRequest = 0

    var body: some View {
        HStack(spacing: 6) {
            if let warning {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.yellow)
                    .help(Text(warning))
                    .accessibilityLabel(Text(warning))
            }
            ShortcutRecorder(hotKey: $hotKey, recordRequest: recordRequest)
        }
    }
}
