import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct GeneralSettingsView: View {
    @Environment(SettingsStore.self) private var store
    @State private var permissions = PermissionStatus()
    @State private var loginItemStatus = LoginItem.status
    @State private var errorAlert: ErrorAlert?
    @State private var exportDocument: SettingsDocument?
    @State private var isImporting = false
    /// 読み込んだが、確認画面でまだ置き換えていない設定と、そのファイル名。
    @State private var pendingImport: (settings: AppSettings, fileName: String)?

    var body: some View {
        @Bindable var store = store

        Form {
            Section("Startup") {
                Toggle("Launch at Login", isOn: launchAtLogin)
                if loginItemStatus == .requiresApproval {
                    LabeledContent {
                        Button("Open…") {
                            LoginItem.openSettings()
                        }
                    } label: {
                        Text("Approval Required")
                        Text("Allow Deborah in Login Items & Extensions in System Settings.")
                    }
                }
            }

            Section {
                LabeledContent {
                    PermissionControl(state: appControlState) {
                        ControlAccess.openSettings()
                    }
                } label: {
                    Text("Control Other Apps")
                    Text("Used for window management and pasting from clipboard history.")
                }
                LabeledContent {
                    PermissionControl(state: pasteAccessState) {
                        ControlAccess.openPrivacySettings(anchor: "Privacy_Pasteboard")
                    }
                } label: {
                    Text("Paste from Other Apps")
                    Text("Used for clipboard history.")
                }
            } header: {
                Text("Permissions")
            } footer: {
                Text("To control other apps, open Privacy & Security > Override System and App Protections in System Settings and add Deborah. Turn on “Control this entire Mac and all apps”, or choose the apps Deborah can control. The Accessibility list is only for assistive apps such as screen readers.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                LabeledContent("Share your settings with another Mac.") {
                    HStack {
                        Button("Export…", action: export)
                        Button("Import…") {
                            isImporting = true
                        }
                    }
                }
            } header: {
                Text("Settings File")
            }
        }
        .formStyle(.grouped)
        .labeledContentStyle(.centered)
        // 許可はシステム設定で変わり、通知も来ないため、表示したときと Deborah が前面に戻ったときに確認し直す
        .onAppear { refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refresh()
        }
        .fileExporter(
            isPresented: Binding(isPresenting: $exportDocument),
            document: exportDocument,
            contentType: .json,
            defaultFilename: SettingsFile.defaultFileName
        ) { result in
            if case .failure(let error) = result {
                showError("Couldn’t export the settings.", error)
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            readImport(result)
        }
        .confirmationDialog(
            "Replace Current Settings?",
            isPresented: Binding(isPresenting: $pendingImport),
            presenting: pendingImport
        ) { pending in
            Button("Replace", role: .destructive) {
                applyImport(pending.settings)
            }
        } message: { pending in
            Text("Your shortcuts, app list, and Launch at Login will be replaced with the contents of “\(pending.fileName)”. This can’t be undone.")
        }
        .alert(
            errorAlert?.title ?? "",
            isPresented: Binding(isPresenting: $errorAlert),
            presenting: errorAlert
        ) { _ in
            Button("OK") {}
        } message: { alert in
            Text(alert.message)
        }
    }

    private struct ErrorAlert {
        let title: LocalizedStringKey
        let message: String
    }

    private func showError(_ title: LocalizedStringKey, _ error: Error) {
        errorAlert = ErrorAlert(title: title, message: error.localizedDescription)
    }

    // MARK: - 書き出し・読み込み

    private func export() {
        do {
            exportDocument = try SettingsDocument(settings: store.settings)
        } catch {
            showError("Couldn’t export the settings.", error)
        }
    }

    /// 選ばれたファイルを読んで確かめ、問題なければ確認画面を出す（まだ置き換えない）。
    private func readImport(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let isAccessing = url.startAccessingSecurityScopedResource()
            defer {
                if isAccessing { url.stopAccessingSecurityScopedResource() }
            }
            let settings = try SettingsFile.decode(Data(contentsOf: url))
            pendingImport = (settings, url.lastPathComponent)
        } catch {
            showError("Couldn’t import the settings.", error)
        }
    }

    /// 今の設定を置き換える（マージはしない）。ログイン項目はシステムの状態なので、ここで登録・解除する。
    private func applyImport(_ settings: AppSettings) {
        var settings = settings
        settings.version = AppSettings.currentVersion
        store.settings = settings
        if settings.general.launchAtLogin != (LoginItem.status != .disabled) {
            setLaunchAtLogin(settings.general.launchAtLogin)
        }
        refresh()
    }

    /// スイッチは登録済みか承認待ちのときにオンにする（承認待ちでも、ユーザーはオンにしたつもりのため）。
    private var launchAtLogin: Binding<Bool> {
        Binding {
            loginItemStatus != .disabled
        } set: { enabled in
            setLaunchAtLogin(enabled)
            refresh()
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try LoginItem.setEnabled(enabled)
        } catch {
            showError("Couldn’t change the login item.", error)
        }
    }

    private func refresh() {
        permissions.refresh()
        loginItemStatus = LoginItem.status
        // 設定の書き出しに今の状態が入るよう、システムの状態を settings.json にも写す
        store.settings.general.launchAtLogin = loginItemStatus != .disabled
    }

    private var appControlState: PermissionControl.State {
        switch permissions.appControl {
        case .allApps: .granted("Allowed")
        case .someApps: .partial("Some Apps")
        case .notAllowed: .missing("Not Allowed")
        }
    }

    private var pasteAccessState: PermissionControl.State {
        switch permissions.pasteAccess {
        case .allowed: .granted("Allowed")
        case .askEachTime: .partial("Ask Each Time")
        case .denied: .missing("Denied")
        }
    }
}

private extension Binding where Value == Bool {
    /// 値があるあいだ true になる。false にすると値を nil に戻す（シートやアラートの表示に使う）。
    init<Wrapped>(isPresenting source: Binding<Wrapped?>) {
        self.init {
            source.wrappedValue != nil
        } set: { isPresented in
            if !isPresented {
                source.wrappedValue = nil
            }
        }
    }
}
