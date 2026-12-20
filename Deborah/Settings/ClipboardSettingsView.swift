import SwiftUI

struct ClipboardSettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(ClipboardHistory.self) private var history

    var body: some View {
        @Bindable var appState = appState

        Form {
            Section {
                Toggle("Record History", isOn: $appState.isClipboardRecordingEnabled)
                HStack {
                    Spacer()
                    // 履歴はメモリ上だけで 24 時間で消えるため、確認なしですぐ削除する
                    Button("Clear History") {
                        history.clear()
                    }
                    .disabled(history.items.isEmpty)
                }
            } header: {
                Text("Recording")
            } footer: {
                Text("Keeps up to 100 items for 24 hours, in memory only.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
