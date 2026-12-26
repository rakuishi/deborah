import AppKit
import Carbon
import Observation
import os

/// ホットキーで呼び出す機能。
enum HotKeyAction: Hashable {
    case searchLauncher
    case clipboardLauncher
    case windowLeft
    case windowRight
    case windowMaximize
    case app(UUID)
}

/// Carbon の RegisterEventHotKey でグローバルホットキーを登録・解除する。
/// 権限は不要で、押されたキーは他のアプリに届かない。
@Observable
final class HotKeyCenter {
    /// 登録に失敗した機能。他のアプリが同じキーを使っている場合など。
    private(set) var failedActions: Set<HotKeyAction> = []

    /// 記録中の ShortcutRecorder。同時に 1 つだけ記録できるようにする。
    var activeRecorderID: UUID?

    /// ホットキーが押されたときに呼ばれる。
    @ObservationIgnored var onPress: ((HotKeyAction) -> Void)?

    @ObservationIgnored private var bindings: [(action: HotKeyAction, hotKey: HotKey)] = []
    @ObservationIgnored private var registrations: [UInt32: (action: HotKeyAction, ref: EventHotKeyRef)] = [:]
    @ObservationIgnored private var eventHandlerRef: EventHandlerRef?
    @ObservationIgnored private var suspendCount = 0

    private let logger = Logger(subsystem: "com.rakuishi.Deborah", category: "HotKeyCenter")

    /// EventHotKeyID の signature。"DBRH"（Deborah）。
    private static let signature: OSType = 0x4442_5248

    init() {
        installEventHandler()
        suspendDuringMenuTracking()
    }

    /// 登録するホットキーをまとめて差し替える。
    func setBindings(_ bindings: [(action: HotKeyAction, hotKey: HotKey)]) {
        self.bindings = bindings
        if suspendCount == 0 {
            registerAll()
        }
    }

    /// ショートカットの記録中など、一時的にすべてのホットキーを止める。resume と対で呼ぶ。
    func suspend() {
        suspendCount += 1
        if suspendCount == 1 {
            unregisterAll()
        }
    }

    func resume() {
        guard suspendCount > 0 else { return }
        suspendCount -= 1
        if suspendCount == 0 {
            registerAll()
        }
    }

    fileprivate func handlePress(id: UInt32) {
        guard let action = registrations[id]?.action else { return }
        onPress?(action)
    }

    /// メニューを開いている間はホットキーを止め、押されたキーをメニューの項目に任せる。
    /// 両方が反応すると、ランチャーが開いてすぐ閉じてしまう。
    private func suspendDuringMenuTracking() {
        let center = NotificationCenter.default
        center.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: nil) { [weak self] _ in
            MainActor.assumeIsolated { self?.suspend() }
        }
        center.addObserver(forName: NSMenu.didEndTrackingNotification, object: nil, queue: nil) { [weak self] _ in
            MainActor.assumeIsolated { self?.resume() }
        }
    }

    private func registerAll() {
        unregisterAll()

        var failed = Set<HotKeyAction>()
        for (index, binding) in bindings.enumerated() {
            let id = UInt32(index + 1)
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(
                binding.hotKey.keyCode,
                binding.hotKey.modifiers.carbonFlags,
                EventHotKeyID(signature: Self.signature, id: id),
                GetApplicationEventTarget(),
                0,
                &ref
            )
            if status == noErr, let ref {
                registrations[id] = (binding.action, ref)
            } else {
                failed.insert(binding.action)
                logger.notice("Failed to register \(binding.hotKey.displayString, privacy: .public) for \(String(describing: binding.action), privacy: .public): \(status)")
            }
        }

        failedActions = failed
    }

    private func unregisterAll() {
        for registration in registrations.values {
            UnregisterEventHotKey(registration.ref)
        }
        registrations.removeAll()
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            hotKeyEventHandler,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )
        if status != noErr {
            logger.error("Failed to install hot key event handler: \(status)")
        }
    }
}

/// Carbon から呼ばれる C 関数。ホットキーのイベントはメインスレッドで届く。
private nonisolated func hotKeyEventHandler(
    _ callRef: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let event, let userData else { return OSStatus(eventNotHandledErr) }

    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )
    guard status == noErr else { return status }

    let center = Unmanaged<HotKeyCenter>.fromOpaque(userData).takeUnretainedValue()
    let id = hotKeyID.id
    MainActor.assumeIsolated {
        center.handlePress(id: id)
    }
    return noErr
}
