import AppKit
import SwiftUI

/// クリックすると記録モードになり、押したキーをホットキーとして登録する入力欄。
/// - Esc：記録を取り消す
/// - Delete：割り当てを解除する
/// - ⌃⌥⌘ のどれかを含まないキーは登録しない（ファンクションキーは例外）
struct ShortcutRecorder: View {
    @Binding var hotKey: HotKey?
    /// 値が変わるたびに記録モードに入る（行のダブルクリックや、アプリを追加した直後に使う）。
    var recordRequest = 0

    @Environment(HotKeyCenter.self) private var center
    @State private var id = UUID()
    @State private var isRecording = false
    @State private var monitor: Any?
    /// 記録中に押されている修飾キー。押した順に「⌥ …」のように表示し、受け取れているかを見えるようにする。
    @State private var liveModifiers: HotKey.Modifiers = []

    var body: some View {
        Button {
            if isRecording {
                stopRecording()
            } else {
                startRecording()
            }
        } label: {
            label
                .frame(minWidth: 96)
        }
        .onChange(of: center.activeRecorderID) { _, newValue in
            // 別の入力欄で記録を始めたら、こちらの記録は止める
            if newValue != id, isRecording {
                stopRecording()
            }
        }
        .onChange(of: recordRequest) {
            startRecording()
        }
        .onDisappear {
            stopRecording()
        }
    }

    @ViewBuilder
    private var label: some View {
        if isRecording {
            if liveModifiers.isEmpty {
                Text("Type Shortcut…")
            } else {
                Text(verbatim: "\(liveModifiers.symbols) …")
                    .monospaced()
            }
        } else if let hotKey {
            Text(verbatim: hotKey.displayString)
                .monospaced()
        } else {
            Text("Record Shortcut")
                .foregroundStyle(.secondary)
        }
    }

    private func startRecording() {
        guard !isRecording else { return }
        // 記録中は登録済みのホットキーを止め、どのキーの組み合わせも受け取れるようにする
        center.suspend()
        isRecording = true
        center.activeRecorderID = id
        liveModifiers = []
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            if event.type == .flagsChanged {
                liveModifiers = HotKey.Modifiers(event.modifierFlags)
                return event
            }
            handle(event)
            return nil
        }
    }

    private func stopRecording() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        guard isRecording else { return }
        isRecording = false
        liveModifiers = []
        if center.activeRecorderID == id {
            center.activeRecorderID = nil
        }
        center.resume()
    }

    private func handle(_ event: NSEvent) {
        let keyCode = UInt32(event.keyCode)
        let modifiers = HotKey.Modifiers(event.modifierFlags)

        if modifiers.isEmpty {
            switch keyCode {
            case 53: // Esc
                stopRecording()
                return
            case 51, 117: // Delete、Forward Delete
                hotKey = nil
                stopRecording()
                return
            default:
                break
            }
        }

        // ⇧ だけでは通常の文字入力とぶつかるため、⌃⌥⌘ のどれかを必須にする
        let hasRequiredModifier = !modifiers.isDisjoint(with: [.control, .option, .command])
        guard hasRequiredModifier || KeyCodeNames.isFunctionKey(keyCode) else {
            NSSound.beep()
            return
        }

        hotKey = HotKey(keyCode: keyCode, modifiers: modifiers)
        stopRecording()
    }
}
