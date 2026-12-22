import AppKit
import FiokaCore
import SwiftUI

/// The window at the edge of the screen: when it opens, when it closes, and what the pointer and keys do in it.
@MainActor
final class DrawerController {
    private let model: DrawerModel
    private let panel = DrawerPanel()
    private let hotkey = Hotkey()
    private var monitors: [Any] = []
    private var swipe = SwipeTracker()

    private var openedByEdge = false
    private var isMenuOpen = false
    private var edgeTimer: Timer?
    private var leaveTimer: Timer?

    init(model: DrawerModel) {
        self.model = model
        model.close = { [weak self] in self?.close() }
        panel.contentView = FirstClickHostingView(rootView: DrawerView(model: model))
        place(on: NSScreen.screens.first)
        panel.orderFrontRegardless()

        hotkey.pressed = { [weak self] in self?.toggle() }
        watch()
    }

    // MARK: Opening and closing

    func toggle() {
        model.isOpen ? close() : open(byEdge: false)
    }

    /// Opened by the edge, the drawer doesn't take the keyboard: you may still be typing in another app.
    func open(byEdge: Bool, on screen: NSScreen? = nil) {
        guard !model.isOpen else { return }
        place(on: screen ?? screenWithPointer)
        openedByEdge = byEdge
        panel.ignoresMouseEvents = false
        panel.orderFrontRegardless()
        if !byEdge {
            panel.makeKey()
            model.searchRequests += 1
        }
        withAnimation(motion(.spring(response: 0.42, dampingFraction: 0.74))) { model.isOpen = true }
        model.refreshIfOld()
    }

    func close() {
        guard model.isOpen else { return }
        leaveTimer?.invalidate()
        panel.ignoresMouseEvents = true
        withAnimation(motion(.spring(response: 0.3, dampingFraction: 0.95))) {
            model.isOpen = false
            model.drag = 0
        }
        model.query = ""
        model.selection = nil
        if panel.isKeyWindow { returnKeyboard() }
    }

    /// A panel that stays on screen keeps the keyboard, so it's taken off and put back once the drawer has closed.
    private func returnKeyboard() {
        Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.model.isOpen else { return }
                self.panel.orderOut(nil)
                self.panel.orderFrontRegardless()
            }
        }
    }

    private func motion(_ animation: Animation) -> Animation? {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : animation
    }

    private func place(on screen: NSScreen?) {
        guard let screen else { return }
        panel.setFrame(DrawerMetrics.window(screen: screen.frame, visible: screen.visibleFrame), display: true)
    }

    private var screenWithPointer: NSScreen? {
        NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? .main
    }

    // MARK: Watching the pointer and the keys

    private func watch() {
        // "Global" monitors see events meant for other apps and "local" ones see Fioka's own.
        // Watching the pointer this way needs no permission from the user.
        let moves: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        add(NSEvent.addGlobalMonitorForEvents(matching: moves) { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerMoved() }
        })
        add(NSEvent.addLocalMonitorForEvents(matching: moves) { [weak self] event in
            MainActor.assumeIsolated { self?.pointerMoved() }
            return event
        })
        add(NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        })
        add(NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            MainActor.assumeIsolated { self?.scrolled(event) ?? false } ? nil : event
        })
        add(NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated { self?.keyPressed(event) ?? false } ? nil : event
        })

        let center = NotificationCenter.default
        center.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.isMenuOpen = true }
        }
        center.addObserver(forName: NSMenu.didEndTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.isMenuOpen = false }
        }
        center.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.place(on: self.panel.screen ?? NSScreen.screens.first)
            }
        }
    }

    private func add(_ monitor: Any?) {
        if let monitor { monitors.append(monitor) }
    }

    private func pointerMoved() {
        model.isOpen ? closeIfPointerLeft() : openIfPushingEdge()
    }

    private var edgeScreen: NSScreen? {
        let screens = NSScreen.screens
        return ScreenEdge.screen(touchedBy: NSEvent.mouseLocation, screens: screens.map { ($0.frame, $0.visibleFrame) }).map { screens[$0] }
    }

    /// Waits a moment at the edge, so that throwing the pointer to the left doesn't open the drawer.
    private func openIfPushingEdge() {
        guard UserDefaults.standard.object(forKey: "opensAtEdge") as? Bool ?? true, edgeScreen != nil else {
            edgeTimer?.invalidate()
            edgeTimer = nil
            return
        }
        guard edgeTimer == nil else { return }
        edgeTimer = .scheduledTimer(withTimeInterval: 0.12, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.edgeTimer = nil
                if let screen = self.edgeScreen, NSEvent.pressedMouseButtons == 0 { self.open(byEdge: true, on: screen) }
            }
        }
    }

    /// Only a drawer opened by the edge closes on its own, and not while it's being used.
    private func closeIfPointerLeft() {
        let isNear = panel.frame.insetBy(dx: -20, dy: -20).contains(NSEvent.mouseLocation)
        guard openedByEdge, !isNear, !isMenuOpen, !model.isSearching else {
            leaveTimer?.invalidate()
            leaveTimer = nil
            return
        }
        guard leaveTimer == nil else { return }
        leaveTimer = .scheduledTimer(withTimeInterval: 0.35, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.leaveTimer = nil
                self?.close()
            }
        }
    }

    /// Returns true when the event was a sideways swipe, so the lists don't scroll as well.
    private func scrolled(_ event: NSEvent) -> Bool {
        guard event.window === panel, model.isOpen, !model.isSearching else { return false }
        let phase: SwipeTracker.Phase = switch true {
        case !event.momentumPhase.isEmpty: .momentum
        case event.phase.contains(.began): .began
        case event.phase.contains(.changed): .changed
        case event.phase.contains(.ended): .ended
        case event.phase.contains(.cancelled): .cancelled
        default: .other
        }
        switch swipe.handle(dx: event.scrollingDeltaX, dy: event.scrollingDeltaY, phase: phase, width: DrawerMetrics.width) {
        case .pass:
            return false
        case .swallow:
            return true
        case .drag(let offset):
            model.drag = SwipeTracker.resisted(offset, index: model.index, count: model.spaces.count)
            return true
        case .settle(let step):
            withAnimation(motion(.spring(response: 0.36, dampingFraction: 0.82))) {
                model.drag = 0
                if step != 0 { model.go(to: model.index + step) }
            }
            return true
        }
    }

    /// Returns true when the key did something, so it isn't also typed into the search field.
    private func keyPressed(_ event: NSEvent) -> Bool {
        guard event.window === panel else { return false }
        guard model.isOpen else { return true } // still closing: nothing should be typed into it
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        if modifiers == .command, let digit = event.charactersIgnoringModifiers.flatMap(Int.init), (1...9).contains(digit) {
            withAnimation(motion(.spring(response: 0.36, dampingFraction: 0.82))) { model.go(to: digit - 1) }
            return true
        }
        guard modifiers.isEmpty else { return false }
        switch event.keyCode {
        case 53: // Escape: first clears the search, then closes
            if model.isSearching { model.query = "" } else { close() }
        case 125: model.moveSelection(by: 1)
        case 126: model.moveSelection(by: -1)
        case 36, 76: model.activateSelection()
        case 123 where model.query.isEmpty, 124 where model.query.isEmpty:
            withAnimation(motion(.spring(response: 0.36, dampingFraction: 0.82))) {
                model.go(to: model.index + (event.keyCode == 124 ? 1 : -1))
            }
        default: return false
        }
        return true
    }
}

/// A borderless window that floats above everything and takes the keyboard without activating Fioka.
final class DrawerPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isMovable = false
        ignoresMouseEvents = true
        acceptsMouseMovedEvents = true
        animationBehavior = .none
        title = "Fioka"
    }

    override var canBecomeKey: Bool { true }

    /// AppKit pushes windows away from the menu bar and the Dock. The drawer knows where it belongs.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// The first click works, even when another app has the keyboard.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
