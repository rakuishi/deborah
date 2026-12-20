import SwiftUI

/// 権限の状態と、システム設定を開くボタン。
struct PermissionControl: View {
    enum State {
        case granted(LocalizedStringKey)
        case partial(LocalizedStringKey)
        case missing(LocalizedStringKey)
    }

    let state: State
    let open: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            switch state {
            case .granted(let text):
                Label(text, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            case .partial(let text):
                Label(text, systemImage: "circle.lefthalf.filled")
                    .foregroundStyle(.secondary)
            case .missing(let text):
                Label(text, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            }
            Button("Open…", action: open)
        }
        .labelStyle(PermissionLabelStyle())
    }
}

/// アイコンだけに色を付け、文字は通常の色にする。
private struct PermissionLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            configuration.title
                .foregroundStyle(.primary)
        }
    }
}
