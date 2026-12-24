import AppKit
import Observation
import SwiftUI

/// 検索ランチャー。入力がアプリ名かシステム操作の名前に部分一致すればそれを開く（実行する）。
/// 複数に一致するときは、このランチャーからよく開くアプリを優先する。
/// それ以外は既定のブラウザで Google 検索を開く。
final class SearchLauncher {
    private let usage: LauncherUsage
    private let model: SearchLauncherModel
    private var panel: LauncherPanel?

    init(usage: LauncherUsage = LauncherUsage()) {
        self.usage = usage
        model = SearchLauncherModel(usage: usage)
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
        switch model.matchedItem {
        case .app(let app):
            close()
            usage.record(app)
            Task {
                try? await NSWorkspace.shared.openApplication(at: app.url, configuration: NSWorkspace.OpenConfiguration())
            }
            return
        case .command(let command):
            close()
            command.perform()
            return
        case nil:
            break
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
    private let usage: LauncherUsage

    init(usage: LauncherUsage) {
        self.usage = usage
    }

    /// 入力に部分一致するアプリかシステム操作。なければ Google 検索になる。
    var matchedItem: LauncherItem? {
        let items = apps.map(LauncherItem.app) + SystemCommand.allCases.map(LauncherItem.command)
        return LauncherItem.bestMatch(for: query, in: items, score: { usage.score(for: $0) })
    }
}

struct SearchLauncherView: View {
    @Bindable var model: SearchLauncherModel
    let onSubmit: () -> Void
    let onCancel: () -> Void

    var body: some View {
        let matchedItem = model.matchedItem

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
                    hint(for: matchedItem)
                }
            }
            .clipped()
        }
        .frame(width: LauncherStyle.width)
        .launcherBackground()
        .registersOpenSettings()
    }

    /// 入力した文字のすぐ後ろに、Enter で何が起きるかを表示する。
    private func hint(for item: LauncherItem?) -> some View {
        HStack(spacing: 8) {
            // 入力と同じ文字を透明で置き、その幅だけヒントを右にずらす
            Text(verbatim: model.query)
                .font(.largeTitle)
                .hidden()
            switch item {
            case .app(let app):
                candidate(name: app.name) {
                    Image(nsImage: app.icon)
                        .resizable()
                        .frame(width: LauncherStyle.iconSize, height: LauncherStyle.iconSize)
                }
                Text("– Open")
                    .font(.title)
                    .foregroundStyle(.secondary)
            case .command(let command):
                candidate(name: command.name) {
                    Image(systemName: command.systemImage)
                        .font(.title2)
                        .frame(width: LauncherStyle.iconSize, height: LauncherStyle.iconSize)
                }
                Text("– Run")
                    .font(.title)
                    .foregroundStyle(.secondary)
            case nil:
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

    /// 候補（アイコンと名前）。Enter で開くものがひと目でわかるよう、背景を付けて強調する。
    private func candidate(name: String, @ViewBuilder icon: () -> some View) -> some View {
        // アプリのアイコンは画像の中に透明な余白があるため、名前との間隔は狭くする（システム操作もそろえる）
        HStack(spacing: 4) {
            icon()
            Text(verbatim: name)
                .font(.title)
        }
        .foregroundStyle(.primary)
        .padding(.leading, 4)
        .padding(.trailing, 10)
        .padding(.vertical, 4)
        .background(Color.accentColor.opacity(0.18), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
