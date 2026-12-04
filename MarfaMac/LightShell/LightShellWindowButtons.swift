#if DEBUG
import AppKit
import SwiftUI

/// Centres the window's close, minimize and zoom buttons in the 48-point bar, as the frame draws them. SwiftUI has no
/// say in where they sit, and a hidden title bar leaves them 28 points high, so AppKit moves them, again after every
/// change that lays the title bar out afresh.
struct LightShellWindowButtons: NSViewRepresentable {
    let barHeight: CGFloat

    func makeNSView(context: Context) -> Probe {
        let probe = Probe()
        probe.barHeight = barHeight
        return probe
    }

    func updateNSView(_ probe: Probe, context: Context) {
        probe.barHeight = barHeight
        probe.place()
    }

    final class Probe: NSView {
        var barHeight: CGFloat = 48
        private var observers: [any NSObjectProtocol] = []

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            observers.forEach(NotificationCenter.default.removeObserver)
            observers = []
            guard let window else { return }
            let names: [Notification.Name] = [
                NSWindow.didResizeNotification, NSWindow.didEndLiveResizeNotification, NSWindow.didBecomeKeyNotification,
                NSWindow.didResignKeyNotification, NSWindow.didExitFullScreenNotification,
            ]
            observers = names.map { name in
                NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.place() }
                }
            }
            DispatchQueue.main.async { self.place() }
        }

        func place() {
            guard let window, !window.styleMask.contains(.fullScreen),
                  let container = window.standardWindowButton(.closeButton)?.superview?.superview
            else { return }
            // The title bar's container grows to the bar's height, so the buttons have room to sit at its centre.
            var frame = container.frame
            if frame.height != barHeight {
                frame.origin.y = window.frame.height - barHeight
                frame.size.height = barHeight
                container.frame = frame
            }
            for kind: NSWindow.ButtonType in [.closeButton, .miniaturizeButton, .zoomButton] {
                guard let button = window.standardWindowButton(kind) else { continue }
                var origin = button.frame.origin
                origin.y = ((container.frame.height - button.frame.height) / 2).rounded()
                button.setFrameOrigin(origin)
            }
        }
    }
}
#endif
