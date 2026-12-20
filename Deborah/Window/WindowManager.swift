import AppKit
import ApplicationServices
import os

/// 前面のアプリのフォーカスされているウィンドウを、画面の左半分・右半分・最大化に動かす。
final class WindowManager {
    enum Action {
        case left, right, maximize
    }

    /// 最大化する前のフレームと、最大化したあとのフレーム（どちらもアクセシビリティの座標）。
    private struct MaximizeRecord {
        var original: CGRect
        var maximized: CGRect
    }

    /// 最大化のトグル用に、ウィンドウごとの記録をメモリ上だけで持つ。
    private var maximizeRecords: [AXUIElement: MaximizeRecord] = [:]
    private static let maxRecordCount = 50

    /// フレームが一致しているとみなす誤差。
    private static let tolerance: CGFloat = 2

    private let logger = Logger(subsystem: "com.rakuishi.Deborah", category: "WindowManager")

    func perform(_ action: Action) {
        guard let app = NSWorkspace.shared.frontmostApplication,
              let bundleIdentifier = app.bundleIdentifier,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier
        else { return }

        guard ControlAccess.isAllowed(toControl: bundleIdentifier) else {
            logger.notice("Not allowed to control \(bundleIdentifier, privacy: .public)")
            ControlAccess.showGuide(for: app.localizedName ?? bundleIdentifier)
            return
        }

        guard let window = focusedWindow(of: app.processIdentifier),
              let current = frame(of: window)
        else {
            logger.notice("No focused window in \(bundleIdentifier, privacy: .public)")
            return
        }

        guard let screen = Self.screen(containing: current) else { return }
        let area = Self.flipped(screen.visibleFrame)

        switch action {
        case .left:
            setFrame(CGRect(x: area.minX, y: area.minY, width: (area.width / 2).rounded(), height: area.height), of: window)
        case .right:
            let width = (area.width / 2).rounded()
            setFrame(CGRect(x: area.maxX - width, y: area.minY, width: width, height: area.height), of: window)
        case .maximize:
            toggleMaximize(window, current: current, area: area)
        }
    }

    private func toggleMaximize(_ window: AXUIElement, current: CGRect, area: CGRect) {
        if let record = maximizeRecords[window], Self.isNearlyEqual(current, record.maximized) {
            setFrame(record.original, of: window)
            maximizeRecords[window] = nil
            return
        }

        setFrame(area, of: window)
        // 最小・最大サイズの制限で area どおりにならないことがあるため、実際のフレームを覚える
        let maximized = frame(of: window) ?? area
        if maximizeRecords.count >= Self.maxRecordCount {
            maximizeRecords.removeAll()
        }
        maximizeRecords[window] = MaximizeRecord(original: current, maximized: maximized)
    }

    // MARK: - アクセシビリティ

    private func focusedWindow(of pid: pid_t) -> AXUIElement? {
        let application = AXUIElementCreateApplication(pid)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(application, kAXFocusedWindowAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID()
        else { return nil }
        return (value as! AXUIElement)
    }

    private func frame(of window: AXUIElement) -> CGRect? {
        guard let origin: CGPoint = attribute(kAXPositionAttribute, of: window, type: .cgPoint),
              let size: CGSize = attribute(kAXSizeAttribute, of: window, type: .cgSize)
        else { return nil }
        return CGRect(origin: origin, size: size)
    }

    private func attribute<T>(_ name: String, of element: AXUIElement, type: AXValueType) -> T? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXValueGetTypeID()
        else { return nil }
        let axValue = value as! AXValue
        let pointer = UnsafeMutablePointer<T>.allocate(capacity: 1)
        defer { pointer.deallocate() }
        guard AXValueGetValue(axValue, type, pointer) else { return nil }
        return pointer.pointee
    }

    /// 位置 → 大きさ → 位置の順に設定する。
    /// 別の画面へ動かすときや、大きさの制限があるときに、1 回だけでは位置がずれることがあるため。
    private func setFrame(_ frame: CGRect, of window: AXUIElement) {
        var origin = frame.origin
        var size = frame.size
        guard let position = AXValueCreate(.cgPoint, &origin),
              let sizeValue = AXValueCreate(.cgSize, &size)
        else { return }
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, position)
        let result = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, position)
        if result != .success {
            logger.notice("Setting window size failed (\(result.rawValue))")
        }
    }

    // MARK: - 座標

    /// アクセシビリティの座標は、メイン画面の左上が原点で下向きが正。AppKit は左下が原点で上向きが正。
    private static var primaryScreenHeight: CGFloat {
        NSScreen.screens.first?.frame.height ?? 0
    }

    /// 上下を反転する。アクセシビリティ → AppKit も、AppKit → アクセシビリティも同じ計算になる。
    private static func flipped(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: primaryScreenHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// ウィンドウが一番大きく重なっている画面。どの画面とも重なっていなければメイン画面。
    private static func screen(containing axFrame: CGRect) -> NSScreen? {
        let frame = flipped(axFrame)
        let best = NSScreen.screens.max { a, b in
            area(a.frame.intersection(frame)) < area(b.frame.intersection(frame))
        }
        if let best, area(best.frame.intersection(frame)) > 0 {
            return best
        }
        return NSScreen.main ?? NSScreen.screens.first
    }

    private static func area(_ rect: CGRect) -> CGFloat {
        rect.isNull ? 0 : rect.width * rect.height
    }

    private static func isNearlyEqual(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) <= tolerance && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
    }
}
