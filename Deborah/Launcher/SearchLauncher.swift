import AppKit
import Observation
import SwiftUI

/// 検索ランチャー。入力がアプリ名に部分一致すればそのアプリを開き、それ以外は既定のブラウザで Google 検索を開く。
final class SearchLauncher {
    private let model = SearchLauncherModel()
    private var panel: LauncherPanel?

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
        let panel = panel ?? makePanel()
        self.panel = panel
        // インストールや削除が反映されるよう、開くたびにアプリの一覧を読み直す
        model.apps = AppIndex.load()
        // 開くたびに入力を空にする
        model.query = ""
        model.focusRequest += 1
        panel.showOnActiveScreen()
    }

    func close() {
        panel?.orderOut(nil)
    }

    private func makePanel() -> LauncherPanel {
        let view = SearchLauncherView(
            model: model,
            onSubmit: { [weak self] in self?.submit() },
            onCancel: { [weak self] in self?.close() }
        )
        let panel = LauncherPanel(contentView: NSHostingView(rootView: view)) { [weak self] in self?.close() }
        panel.onCancel = { [weak self] in self?.close() }
        return panel
    }

    private func submit() {
        if let app = model.matchedApp {
            close()
            Task {
                try? await NSWorkspace.shared.openApplication(at: app.url, configuration: NSWorkspace.OpenConfiguration())
            }
            return
        }

        let query = model.query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, let url = Self.googleSearchURL(for: query) else { return }
        NSWorkspace.shared.open(url)
        close()
    }

    static func googleSearchURL(for query: String) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.google.com"
        components.path = "/search"
        components.queryItems = [URLQueryItem(name: "q", value: query)]
        // URLComponents は「+」をエンコードしないが、Google は「+」を空白として扱うため、明示的にエンコードする
        components.percentEncodedQuery = components.percentEncodedQuery?
            .replacingOccurrences(of: "+", with: "%2B")
        return components.url
    }
}

@Observable
final class SearchLauncherModel {
    var query = ""
    var focusRequest = 0
    var apps: [AppEntry] = []

    /// 入力に部分一致するアプリ。なければ Google 検索になる。
    var matchedApp: AppEntry? {
        AppIndex.bestMatch(for: query, in: apps)
    }
}

struct SearchLauncherView: View {
    @Bindable var model: SearchLauncherModel
    let onSubmit: () -> Void
    let onCancel: () -> Void

    var body: some View {
        let matchedApp = model.matchedApp

        LauncherSearchBar(systemImage: "magnifyingglass") {
            ZStack(alignment: .leading) {
                LauncherTextField(
                    text: $model.query,
                    placeholder: String(localized: "Search Apps or Google"),
                    focusRequest: model.focusRequest,
                    onSubmit: onSubmit,
                    onCancel: onCancel
                )
                if !model.query.isEmpty {
                    hint(for: matchedApp)
                }
            }
            .clipped()
        }
        .frame(width: LauncherStyle.width)
        .launcherBackground()
        .registersOpenSettings()
    }

    /// 入力した文字のすぐ後ろに、Enter で何が起きるかを表示する。
    private func hint(for app: AppEntry?) -> some View {
        HStack(spacing: 8) {
            // 入力と同じ文字を透明で置き、その幅だけヒントを右にずらす
            Text(verbatim: model.query)
                .font(.largeTitle)
                .hidden()
            if let app {
                // アプリのアイコンは画像の中に透明な余白があるため、名前との間隔は狭くする
                HStack(spacing: 4) {
                    Image(nsImage: app.icon)
                        .resizable()
                        .frame(width: LauncherStyle.iconSize, height: LauncherStyle.iconSize)
                    // アプリ名は入力と同じ文字色、「を開く」は「で検索」と同じ薄い色にする
                    Text(verbatim: app.name)
                        .font(.title)
                        .foregroundStyle(.primary)
                }
                Text("– Open")
                    .font(.title)
                    .foregroundStyle(.secondary)
            } else {
                Text("– Search Google")
                    .font(.title)
                    .foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
        .fixedSize()
        // NSTextField の文字は左に少し余白があるため、それに合わせる
        .padding(.leading, 2)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
    }
}
