import AppKit
import SwiftUI

/// A short note at the top centre of the screen under the pointer ("Copied to clipboard") that goes by itself. Never
/// takes focus and lets clicks through, so the person can paste right away.
@MainActor
public final class ToastController {
    private static let dwell: Duration = .seconds(2)
    private var panel: NSPanel?
    private var dismissal: Task<Void, Never>?

    public init() {}

    public func show(_ message: String) {
        dismissal?.cancel()
        panel?.orderOut(nil)

        let host = NSHostingView(rootView: ToastView(message: message))
        let size = host.fittingSize
        let panel = PillPanel(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.contentView = host
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        if let frame = screen?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: (frame.midX - size.width / 2).rounded(), y: frame.maxY - size.height))
        }
        panel.orderFrontRegardless()
        self.panel = panel
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: message, .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])

        dismissal = Task { [weak self] in
            try? await Task.sleep(for: Self.dwell)
            guard !Task.isCancelled else { return }
            await NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                panel.animator().alphaValue = 0
            }
            panel.orderOut(nil)
            if self?.panel === panel { self?.panel = nil }
        }
    }
}

private struct ToastView: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "checkmark.circle.fill")
            .font(.callout.weight(.medium))
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .compatGlass(in: Capsule())
            .padding(16) // room for the shadow
            .fixedSize()
    }
}
