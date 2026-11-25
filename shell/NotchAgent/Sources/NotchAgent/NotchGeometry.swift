import AppKit

/// Where the hardware notch actually is, and what to do on Macs that have none.
struct NotchGeometry {
    let screen: NSScreen
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    let hasNotch: Bool

    /// The MacBook's own display whenever it's on, including at a resolution
    /// that hides the notch. Lid closed, the display with the menu bar.
    static func pick<S>(_ screens: [S], notched: (S) -> Bool, builtIn: (S) -> Bool) -> S? {
        screens.first(where: notched) ?? screens.first(where: builtIn) ?? screens.first
    }

    private static func displayID(_ screen: NSScreen) -> CGDirectDisplayID? {
        screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }

    private static func isBuiltIn(_ screen: NSScreen) -> Bool {
        displayID(screen).map { CGDisplayIsBuiltin($0) != 0 } ?? false
    }

    /// A notch as last measured, and the screen size it was measured at.
    struct Notch: Equatable {
        let width: CGFloat
        let height: CGFloat
        let frame: CGRect
    }

    /// Switching to or from a full-screen desktop can briefly report no notch on
    /// a display that has one, which would move the island and rebuild it. At
    /// the same screen size the notch can't have gone anywhere, so the last
    /// measurement stands in. A different size is a real change and is believed.
    static func settle(measured: Notch?, frame: CGRect, remembered: Notch?) -> Notch? {
        if let measured { return measured }
        if let remembered, remembered.frame == frame { return remembered }
        return nil
    }

    @MainActor private static var remembered: [CGDirectDisplayID: Notch] = [:]

    /// nil only in the moment macOS has no displays at all, mid-reconfiguration.
    @MainActor static func current() -> NotchGeometry? {
        guard let screen = pick(NSScreen.screens, notched: { $0.safeAreaInsets.top > 0 }, builtIn: isBuiltIn) else {
            return nil
        }
        let inset = screen.safeAreaInsets.top
        let left = screen.auxiliaryTopLeftArea?.width ?? 0
        let right = screen.auxiliaryTopRightArea?.width ?? 0
        let measured = inset > 0 && left > 0 && right > 0
            ? Notch(width: screen.frame.width - left - right, height: inset, frame: screen.frame)
            : nil
        let id = displayID(screen)
        let notch = settle(measured: measured, frame: screen.frame, remembered: id.flatMap { remembered[$0] })
        if let id, let measured { remembered[id] = measured }
        return NotchGeometry(
            screen: screen,
            notchWidth: notch?.width ?? 180,
            notchHeight: notch?.height ?? 32,
            hasNotch: notch != nil
        )
    }

    /// Frame for the window, in screen coordinates, sized to hold the expanded panel.
    func windowFrame(expandedWidth: CGFloat, expandedHeight: CGFloat) -> NSRect {
        let width = max(expandedWidth, notchWidth)
        let frame = screen.frame
        return NSRect(
            x: frame.midX - width / 2,
            y: frame.maxY - expandedHeight,
            width: width,
            height: expandedHeight
        )
    }
}
