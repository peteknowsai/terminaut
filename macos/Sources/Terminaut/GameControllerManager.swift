import Foundation
import GameController
import Combine
import Carbon.HIToolbox
import ApplicationServices

/// Manages game controller input for Terminaut navigation
/// Designed for 8BitDo Pro 2 and similar controllers
class GameControllerManager: ObservableObject {
    static let shared = GameControllerManager()

    /// Current connected controller
    @Published var connectedController: GCController?

    /// Controller button events - views subscribe to these
    @Published var lastButtonPress: ControllerButton?

    /// D-pad direction events
    @Published var lastDirection: ControllerDirection?

    /// Right trigger held state (for voice dictation)
    @Published var rightTriggerHeld: Bool = false

    /// Right stick scroll value (-1 to 1, negative = scroll up, positive = scroll down)
    @Published var scrollValue: Float = 0

    /// Select mode active (right stick sends Shift+Arrow for text selection)
    @Published var selectModeActive: Bool = false

    /// Cursor mode active (left stick controls mouse cursor, L3 clicks)
    @Published var cursorModeActive: Bool = false

    /// Left trigger held state (for flip screen overlay)
    @Published var leftTriggerHeld: Bool = false

    /// When true, L2 is used for flip screen only (no keyboard shortcut)
    @Published var flipScreenEnabled: Bool = false

    /// Is a controller currently connected?
    var isConnected: Bool { connectedController != nil }

    private var cancellables = Set<AnyCancellable>()
    private var scrollTimer: Timer?
    private var cursorTimer: Timer?
    private var lastL3PressTime: Date?
    private let l3DoubleTapThreshold: TimeInterval = 0.4
    private var currentCursorVelocity: (x: Float, y: Float) = (0, 0)

    // MARK: - Button Types

    enum ControllerButton: String {
        case a = "A"           // Confirm (Enter) / vim: Enter
        case b = "B"           // vim: insert mode (i)
        case x = "X"           // vim: delete line (dd)
        case y = "Y"           // Shift-Tab (cycle modes)
        case leftBumper = "L"  // Previous tab / vim: undo (u)
        case rightBumper = "R" // Next tab / vim: paste (p)
        case start = "Start"   // Menu
        case select = "Select" // Return to launcher
        case leftPaddle = "L4" // Shift-Tab
        case rightPaddle = "R4" // Escape
        case leftStickClick = "L3" // Vim mode ON
        case rightStickClick = "R3" // Vim mode OFF
    }

    enum ControllerDirection: String {
        case up = "Up"
        case down = "Down"
        case left = "Left"
        case right = "Right"
    }

    // MARK: - Initialization

    private init() {
        setupControllerDiscovery()
    }

    /// Start watching for controllers
    func start() {
        // Check for already connected controllers
        if let controller = GCController.controllers().first {
            setupController(controller)
        }
    }

    /// Stop controller monitoring
    func stop() {
        connectedController?.extendedGamepad?.valueChangedHandler = nil
        connectedController = nil
    }

    // MARK: - Controller Discovery

    private func setupControllerDiscovery() {
        // Watch for controller connections
        NotificationCenter.default.publisher(for: .GCControllerDidConnect)
            .sink { [weak self] notification in
                if let controller = notification.object as? GCController {
                    print("🎮 Controller connected: \(controller.vendorName ?? "Unknown")")
                    self?.setupController(controller)
                }
            }
            .store(in: &cancellables)

        // Watch for controller disconnections
        NotificationCenter.default.publisher(for: .GCControllerDidDisconnect)
            .sink { [weak self] notification in
                if let controller = notification.object as? GCController,
                   controller == self?.connectedController {
                    print("🎮 Controller disconnected")
                    self?.connectedController = nil
                }
            }
            .store(in: &cancellables)

        // Start wireless controller discovery
        GCController.startWirelessControllerDiscovery {
            print("🎮 Wireless controller discovery completed")
        }
    }

    // MARK: - Controller Setup

    private func setupController(_ controller: GCController) {
        connectedController = controller

        // Probe all available inputs first
        probeControllerInputs(controller)

        // Prefer extended gamepad (full controller with dual sticks)
        if let gamepad = controller.extendedGamepad {
            setupExtendedGamepad(gamepad)
        }
        // Fall back to micro gamepad (simpler controllers)
        else if let microGamepad = controller.microGamepad {
            setupMicroGamepad(microGamepad)
        }

        // Try to set up paddle buttons via physical input profile
        setupPaddleButtons(controller)

        // Log controller info
        print("🎮 Controller product category: \(controller.productCategory)")
        if let battery = controller.battery {
            print("🎮 Battery: \(Int(battery.batteryLevel * 100))% (\(battery.batteryState.rawValue))")
        }
    }

    /// Probe and log all available inputs on the controller
    private func probeControllerInputs(_ controller: GCController) {
        print("🎮 ========== CONTROLLER INPUT PROBE ==========")
        print("🎮 Vendor: \(controller.vendorName ?? "Unknown")")
        print("🎮 Product Category: \(controller.productCategory)")

        let profile = controller.physicalInputProfile

        print("🎮 --- BUTTONS (\(profile.buttons.count)) ---")
        for (name, _) in profile.buttons.sorted(by: { $0.key < $1.key }) {
            print("🎮   Button: \(name)")
        }

        print("🎮 --- AXES (\(profile.axes.count)) ---")
        for (name, _) in profile.axes.sorted(by: { $0.key < $1.key }) {
            print("🎮   Axis: \(name)")
        }

        print("🎮 --- DPADS (\(profile.dpads.count)) ---")
        for (name, _) in profile.dpads.sorted(by: { $0.key < $1.key }) {
            print("🎮   DPad: \(name)")
        }

        print("🎮 ============================================")
    }

    /// Set up paddle buttons if available via physical input profile
    private func setupPaddleButtons(_ controller: GCController) {
        let profile = controller.physicalInputProfile

        // Common names for paddle buttons across different controllers
        let paddleNames = [
            "Button Paddle1", "Button Paddle2",  // Common naming
            "Button Paddle 1", "Button Paddle 2",
            "Paddle 1", "Paddle 2",
            "P1", "P2",
            "Button P1", "Button P2",
            "Back Left", "Back Right",
            "Button Back Left", "Button Back Right"
        ]

        for name in paddleNames {
            if let button = profile.buttons[name] {
                print("🎮 Found paddle button: \(name)")
                let isPaddle1 = name.contains("1") || name.lowercased().contains("left")
                button.pressedChangedHandler = { [weak self] _, _, pressed in
                    if pressed {
                        print("🎮 Paddle pressed: \(name)")
                        self?.handleButton(isPaddle1 ? .leftPaddle : .rightPaddle)
                    }
                }
            }
        }
    }

    private func setupExtendedGamepad(_ gamepad: GCExtendedGamepad) {
        // D-pad
        gamepad.dpad.valueChangedHandler = { [weak self] _, xValue, yValue in
            self?.handleDpad(x: xValue, y: yValue)
        }

        // Face buttons - 8BitDo uses Nintendo layout in Switch mode
        // A = East (confirm), B = South (back), X = North, Y = West
        gamepad.buttonA.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.a) }
        }

        gamepad.buttonB.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.b) }
        }

        gamepad.buttonX.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.x) }
        }

        gamepad.buttonY.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.y) }
        }

        // Bumpers
        gamepad.leftShoulder.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.leftBumper) }
        }

        gamepad.rightShoulder.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.rightBumper) }
        }

        // Menu buttons
        gamepad.buttonMenu.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.start) }
        }

        gamepad.buttonOptions?.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.select) }
        }

        // Left stick can also be used for navigation
        gamepad.leftThumbstick.valueChangedHandler = { [weak self] _, xValue, yValue in
            self?.handleThumbstick(x: xValue, y: yValue)
        }

        // Right trigger (R2) - Voice dictation (simulates holding backslash)
        gamepad.rightTrigger.pressedChangedHandler = { [weak self] _, value, pressed in
            print("🎮 R2 TRIGGER: pressed=\(pressed), value=\(value)")
            self?.handleRightTrigger(pressed: pressed)
        }

        // Right stick - Terminal scrolling
        gamepad.rightThumbstick.valueChangedHandler = { [weak self] _, _, yValue in
            self?.handleRightThumbstick(y: yValue)
        }

        // Left stick click (L3) - Double-tap toggles cursor mode, single click = mouse click in cursor mode
        gamepad.leftThumbstickButton?.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed {
                self?.handleL3Press()
            }
        }

        // Right stick click (R3) - Toggle select mode for text selection/copying
        gamepad.rightThumbstickButton?.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed {
                print("🎮 R3 clicked!")
                self?.toggleSelectMode()
                self?.handleButton(.rightStickClick)
            }
        }

        // Left trigger (L2) - Mouse hold in cursor mode, Shift-Tab otherwise
        gamepad.leftTrigger.pressedChangedHandler = { [weak self] _, _, pressed in
            self?.handleL2(pressed: pressed)
        }

        // Note: 8BitDo Pro 2 back paddles are programmable on the controller itself
        // They can be mapped to any button. For now, we use L2 for Shift-Tab
        // and the physical back paddle can be programmed to L2 via 8BitDo Ultimate Software

        // Home button - could be used for special actions
        gamepad.buttonHome?.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed {
                print("🎮 Home button pressed")
            }
        }
    }

    // MARK: - Select Mode (for text selection/copying)

    private func toggleSelectMode() {
        DispatchQueue.main.async {
            self.selectModeActive.toggle()
            print("🎮 Select mode: \(self.selectModeActive ? "ON" : "OFF")")

            // Stop scrolling when entering/exiting select mode
            if self.selectModeActive {
                self.stopScrolling()
            }
        }
    }

    // MARK: - Cursor Mode (L3 double-tap toggle, L2 holds mouse, left stick moves cursor)

    private func handleL3Press() {
        let now = Date()

        // Check for double-tap
        if let lastPress = lastL3PressTime,
           now.timeIntervalSince(lastPress) < l3DoubleTapThreshold {
            // Double-tap detected - toggle cursor mode
            toggleCursorMode()
            lastL3PressTime = nil  // Reset to prevent triple-tap
        } else {
            // First tap - record time, and if not in cursor mode send "i"
            if !cursorModeActive {
                handleButton(.leftStickClick)
            }
            lastL3PressTime = now
        }
    }

    private func handleL2(pressed: Bool) {
        print("🎮 L2: pressed=\(pressed), flipScreenEnabled=\(flipScreenEnabled), cursorModeActive=\(cursorModeActive)")

        // Track L2 held state for flip screen (unconditional)
        DispatchQueue.main.async {
            self.leftTriggerHeld = pressed
        }

        if cursorModeActive {
            // In cursor mode, L2 = mouse button hold/release
            print("🎮 L2: cursor mode - mouse \(pressed ? "down" : "up")")
            if pressed {
                mouseDown()
            } else {
                mouseUp()
            }
        } else if !flipScreenEnabled {
            // Not in cursor mode and flip screen not enabled, L2 = Shift-Tab
            print("🎮 L2: sending Shift-Tab (flipScreenEnabled=false)")
            if pressed {
                handleButton(.leftPaddle)
            }
        } else {
            print("🎮 L2: flip screen only (no keyboard action)")
        }
    }

    private func toggleCursorMode() {
        DispatchQueue.main.async {
            self.cursorModeActive.toggle()
            print("🎮 Cursor mode: \(self.cursorModeActive ? "ON" : "OFF")")

            if !self.cursorModeActive {
                self.stopCursorMovement()
                // Make sure mouse is released when exiting cursor mode
                self.mouseUp()
            }
        }
    }

    private func startCursorMovement(x: Float, y: Float) {
        currentCursorVelocity = (x, y)

        // Only create timer if not already running
        guard cursorTimer == nil else { return }

        let baseSpeed: Double = 12.0  // pixels per tick at full deflection (50% faster)
        let interval: Double = 0.016  // ~60fps

        cursorTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let deltaX = CGFloat(self.currentCursorVelocity.x * Float(baseSpeed))
            let deltaY = CGFloat(-self.currentCursorVelocity.y * Float(baseSpeed))  // Invert Y (stick up = cursor up)
            self.moveCursor(deltaX: deltaX, deltaY: deltaY)
        }
    }

    private func stopCursorMovement() {
        cursorTimer?.invalidate()
        cursorTimer = nil
        currentCursorVelocity = (0, 0)
    }

    private func moveCursor(deltaX: CGFloat, deltaY: CGFloat) {
        // Get current mouse location
        let currentLocation = NSEvent.mouseLocation

        // Convert to screen coordinates (NSEvent.mouseLocation is in screen coords with Y from bottom)
        guard let screen = NSScreen.main else { return }
        let screenHeight = screen.frame.height

        // Calculate new position
        var newX = currentLocation.x + deltaX
        var newY = currentLocation.y - deltaY  // NSEvent Y is from bottom, delta expects top-down

        // Clamp to screen bounds
        newX = max(0, min(newX, screen.frame.width))
        newY = max(0, min(newY, screenHeight))

        // Convert to CGEvent coordinates (Y from top)
        let cgY = screenHeight - newY

        // Move the cursor
        CGWarpMouseCursorPosition(CGPoint(x: newX, y: cgY))
    }

    private var isMouseDown = false

    private func mouseDown() {
        guard !isMouseDown else { return }
        isMouseDown = true

        let currentLocation = NSEvent.mouseLocation
        guard let screen = NSScreen.main else { return }
        let screenHeight = screen.frame.height
        let cgY = screenHeight - currentLocation.y

        let clickPoint = CGPoint(x: currentLocation.x, y: cgY)

        guard let event = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: clickPoint, mouseButton: .left) else {
            return
        }
        event.post(tap: .cghidEventTap)

        print("🎮 Mouse DOWN at (\(Int(currentLocation.x)), \(Int(currentLocation.y)))")
    }

    private func mouseUp() {
        guard isMouseDown else { return }
        isMouseDown = false

        let currentLocation = NSEvent.mouseLocation
        guard let screen = NSScreen.main else { return }
        let screenHeight = screen.frame.height
        let cgY = screenHeight - currentLocation.y

        let clickPoint = CGPoint(x: currentLocation.x, y: cgY)

        guard let event = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: clickPoint, mouseButton: .left) else {
            return
        }
        event.post(tap: .cghidEventTap)

        print("🎮 Mouse UP at (\(Int(currentLocation.x)), \(Int(currentLocation.y)))")
    }

    // MARK: - Terminal Scrolling (Right Stick)

    private let scrollDeadzone: Float = 0.3

    private func handleRightThumbstick(y: Float) {
        // Apply deadzone
        if abs(y) < scrollDeadzone {
            if !selectModeActive {
                stopScrolling()
            }
            selectModeLastDirection = nil
            return
        }

        // Select mode: send Shift+Arrow keys for text selection
        if selectModeActive {
            let direction: ControllerDirection = y > 0 ? .up : .down
            print("🎮 Right stick in SELECT mode: y=\(y), direction=\(direction)")
            // Only fire on direction change to avoid key repeat flood
            if direction != selectModeLastDirection {
                selectModeLastDirection = direction
                sendSelectModeArrow(direction: direction)
            }
            return
        }

        print("🎮 Right stick in SCROLL mode: y=\(y)")

        // Scroll mode (default): scroll terminal
        // Invert: stick up (positive y) = scroll up (see earlier content)
        let scrollDirection = -y

        DispatchQueue.main.async {
            self.scrollValue = scrollDirection
        }

        startScrolling(direction: scrollDirection)
    }

    private var selectModeLastDirection: ControllerDirection?

    /// Send Shift+Arrow key for text selection in select mode
    private func sendSelectModeArrow(direction: ControllerDirection) {
        let keyCode: CGKeyCode
        switch direction {
        case .up: keyCode = 126
        case .down: keyCode = 125
        case .left: keyCode = 123
        case .right: keyCode = 124
        }

        // Create Shift+Arrow key event
        guard let keyDown = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false) else {
            return
        }

        keyDown.flags = .maskShift
        keyUp.flags = .maskShift

        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    private func startScrolling(direction: Float) {
        // Stop any existing timer
        scrollTimer?.invalidate()

        // Calculate scroll speed based on stick deflection
        // Higher interval = slower scroll
        let speed = abs(direction)
        let interval = Double(0.1125 / speed)  // Faster when pushed further

        scrollTimer = Timer.scheduledTimer(withTimeInterval: max(0.045, interval), repeats: true) { [weak self] _ in
            self?.sendScrollEvent(direction: direction)
        }

        // Fire immediately
        sendScrollEvent(direction: direction)
    }

    private func stopScrolling() {
        scrollTimer?.invalidate()
        scrollTimer = nil
        DispatchQueue.main.async {
            self.scrollValue = 0
        }
    }

    private func sendScrollEvent(direction: Float) {
        // Create scroll wheel event
        // Positive direction = scroll up (content moves down), negative = scroll down
        // Use at least 1 line, scaled by direction magnitude
        let sign: Float = direction > 0 ? 1 : -1
        let scrollAmount = Int32(sign * max(1, abs(direction) * 2))  // 1-2 lines per tick

        guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: scrollAmount, wheel2: 0, wheel3: 0) else {
            return
        }

        // Post to key window's center so scroll works even without mouse focus
        if let window = NSApp.keyWindow, let screen = NSScreen.main {
            let windowFrame = window.frame
            let centerPoint = CGPoint(
                x: windowFrame.midX,
                y: screen.frame.height - windowFrame.midY  // Flip Y for CGEvent coords
            )
            event.location = centerPoint
        }

        event.post(tap: .cghidEventTap)
    }

    // MARK: - Voice Dictation (Right Trigger)

    /// Track if we've already prompted for accessibility this session
    private var hasPromptedForAccessibility = false
    /// Cache the accessibility permission result
    private var cachedAccessibilityPermission: Bool?

    private func handleRightTrigger(pressed: Bool) {
        print("🎮 handleRightTrigger called: pressed=\(pressed)")
        DispatchQueue.main.async {
            self.rightTriggerHeld = pressed
        }
        simulateBackslashKey(pressed: pressed)
    }

    /// Check if we have accessibility permissions (required for CGEvent posting)
    private func checkAccessibilityPermissions() -> Bool {
        // If we already have permission cached as true, use that
        if cachedAccessibilityPermission == true {
            return true
        }

        // Check without prompting - never prompt automatically
        let trusted = AXIsProcessTrustedWithOptions(nil)

        if trusted {
            cachedAccessibilityPermission = true
            print("🎮 Accessibility permissions GRANTED")
            return true
        }

        // Log once per session, but don't prompt
        if !hasPromptedForAccessibility {
            hasPromptedForAccessibility = true
            print("🎮 Accessibility permissions not granted - R2 voice dictation disabled")
            print("🎮 To enable: System Settings > Privacy & Security > Accessibility > add Terminaut")
        }

        return false
    }

    /// Simulate holding/releasing the backslash key for Aqua voice dictation
    private func simulateBackslashKey(pressed: Bool) {
        // Check permissions first
        guard checkAccessibilityPermissions() else {
            if pressed {
                print("🎮 Cannot activate voice dictation - accessibility permissions not granted")
            }
            return
        }

        // Backslash key code is 42 (kVK_ANSI_Backslash)
        let keyCode: CGKeyCode = 42

        // Use nil source like the working mouse events do
        guard let event = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: pressed) else {
            print("🎮 Failed to create keyboard event")
            return
        }

        event.post(tap: .cghidEventTap)
        print("🎮 Backslash key \(pressed ? "DOWN" : "UP") posted")
    }

    private func setupMicroGamepad(_ gamepad: GCMicroGamepad) {
        gamepad.dpad.valueChangedHandler = { [weak self] _, xValue, yValue in
            self?.handleDpad(x: xValue, y: yValue)
        }

        gamepad.buttonA.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.a) }
        }

        gamepad.buttonX.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { self?.handleButton(.b) }
        }
    }

    // MARK: - Input Handling

    private var lastDpadState: (x: Float, y: Float) = (0, 0)

    private func handleDpad(x: Float, y: Float) {
        // Debounce - only trigger on state change
        guard (x, y) != lastDpadState else { return }
        lastDpadState = (x, y)

        // Map to discrete directions
        if y > 0.5 {
            handleDirection(.up)
        } else if y < -0.5 {
            handleDirection(.down)
        }

        if x < -0.5 {
            handleDirection(.left)
        } else if x > 0.5 {
            handleDirection(.right)
        }
    }

    private var lastThumbstickDirection: ControllerDirection?
    private let thumbstickDeadzone: Float = 0.5
    private let cursorDeadzone: Float = 0.2  // Smaller deadzone for cursor mode

    private func handleThumbstick(x: Float, y: Float) {
        // Cursor mode: move mouse cursor
        if cursorModeActive {
            handleCursorMovement(x: x, y: y)
            return
        }

        // Normal mode: D-pad style navigation
        var direction: ControllerDirection?

        // Determine direction with deadzone
        if abs(y) > abs(x) {
            if y > thumbstickDeadzone { direction = .up }
            else if y < -thumbstickDeadzone { direction = .down }
        } else {
            if x < -thumbstickDeadzone { direction = .left }
            else if x > thumbstickDeadzone { direction = .right }
        }

        // Only fire on direction change
        if direction != lastThumbstickDirection {
            lastThumbstickDirection = direction
            if let dir = direction {
                print("🎮 LEFT thumbstick direction: \(dir)")
                handleDirection(dir)
            }
        }
    }

    private func handleCursorMovement(x: Float, y: Float) {
        let magnitude = sqrt(x * x + y * y)

        if magnitude < cursorDeadzone {
            stopCursorMovement()
            return
        }

        // Start or update cursor movement
        startCursorMovement(x: x, y: y)
    }

    private func handleDirection(_ direction: ControllerDirection) {
        DispatchQueue.main.async {
            self.lastDirection = direction
            // Clear after a short delay to prevent stale values when views re-subscribe
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if self.lastDirection == direction {
                    self.lastDirection = nil
                }
            }
        }
    }

    private func handleButton(_ button: ControllerButton) {
        DispatchQueue.main.async {
            print("🎮 Button: \(button.rawValue)")
            self.lastButtonPress = button
            // Clear after a delay to prevent stale values when views re-subscribe
            // Use longer delay to ensure all subscribers have processed the event
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if self.lastButtonPress == button {
                    self.lastButtonPress = nil
                }
            }
        }
    }
}

// MARK: - Convenience for SwiftUI

extension GameControllerManager {
    /// Human-readable controller name
    var controllerName: String {
        connectedController?.vendorName ?? "No Controller"
    }

    /// Battery percentage (0-100) if available and reliable
    var batteryPercentage: Int? {
        guard let battery = connectedController?.battery else { return nil }
        // Only return battery level if the state indicates it's actually being reported
        // Unknown state often means the controller doesn't support battery reporting
        if battery.batteryState == .unknown {
            return nil
        }
        return Int(battery.batteryLevel * 100)
    }
}
