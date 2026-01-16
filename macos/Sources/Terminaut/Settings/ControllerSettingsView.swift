import SwiftUI
import Combine
import GameController

/// Controller settings with live button tester
struct ControllerSettingsView: View {
    @ObservedObject var controllerManager = GameControllerManager.shared
    @State private var lastPressedButton: String = "None"
    @State private var lastPressedTime: Date = Date()
    @State private var availableInputs: [InputInfo] = []
    @State private var controllerCancellables = Set<AnyCancellable>()
    @State private var ignoreControllerInput: Bool = true

    var onBack: () -> Void

    struct InputInfo: Identifiable {
        let id = UUID()
        let name: String
        let type: InputType
        var isPressed: Bool = false

        enum InputType: String {
            case button = "Button"
            case axis = "Axis"
            case dpad = "D-Pad"
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: onBack) {
                        HStack(spacing: 8) {
                            Image(systemName: "chevron.left")
                            Text("Settings")
                        }
                        .font(.system(size: 16, design: .monospaced))
                        .foregroundColor(.gray)
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }
                .padding(.horizontal, 40)
                .padding(.top, 20)

                Text("CONTROLLER")
                    .font(.system(size: 48, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 40)
                    .padding(.bottom, 20)

                ScrollView {
                    VStack(spacing: 24) {
                        // Connection Status
                        connectionStatusPanel

                        // Live Button Tester
                        buttonTesterPanel

                        // Available Inputs
                        availableInputsPanel

                        // Current Mappings Reference
                        mappingsReferencePanel
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 40)
                }

                // Footer
                footerView
            }
        }
        .onAppear {
            setupControllerBindings()
            probeInputs()
            ignoreControllerInput = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                ignoreControllerInput = false
            }
        }
        .onDisappear {
            controllerCancellables.removeAll()
        }
    }

    // MARK: - Panels

    private var connectionStatusPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("CONNECTION")

            HStack(spacing: 16) {
                Image(systemName: controllerManager.isConnected ? "gamecontroller.fill" : "gamecontroller")
                    .font(.system(size: 32))
                    .foregroundColor(controllerManager.isConnected ? .green : .gray)

                VStack(alignment: .leading, spacing: 4) {
                    Text(controllerManager.isConnected ? controllerManager.controllerName : "No Controller")
                        .font(.system(size: 20, weight: .semibold, design: .monospaced))
                        .foregroundColor(controllerManager.isConnected ? .white : .gray)

                    if controllerManager.isConnected {
                        if let controller = controllerManager.connectedController {
                            Text(controller.productCategory)
                                .font(.system(size: 14, design: .monospaced))
                                .foregroundColor(.gray)
                        }
                    }
                }

                Spacer()
            }
            .padding(16)
            .background(panelBackground)
        }
    }

    private var buttonTesterPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("BUTTON TESTER")

            VStack(spacing: 16) {
                Text("Press any button on your controller")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray)

                Text(lastPressedButton)
                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                    .foregroundColor(lastPressedButton == "None" ? .gray : .cyan)
                    .animation(.easeInOut(duration: 0.1), value: lastPressedButton)

                if lastPressedButton != "None" {
                    Text(timeAgo(lastPressedTime))
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.gray.opacity(0.7))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .background(panelBackground)
        }
    }

    private var availableInputsPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("AVAILABLE INPUTS (\(availableInputs.count))")

            if availableInputs.isEmpty {
                Text("No controller connected")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .background(panelBackground)
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 8) {
                    ForEach(availableInputs) { input in
                        InputBadge(input: input)
                    }
                }
                .padding(16)
                .background(panelBackground)
            }
        }
    }

    private var mappingsReferencePanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("CURRENT MAPPINGS")

            VStack(spacing: 8) {
                mappingRow("A", "Enter / Confirm")
                mappingRow("B", "Escape / Back")
                mappingRow("X", "dd (vim delete line)")
                mappingRow("Y", "yy (vim yank line)")
                mappingRow("L/R Bumpers", "Switch tabs")
                mappingRow("L2", "Shift-Tab")
                mappingRow("R2", "Voice dictation (hold)")
                mappingRow("L3", "Insert mode (i)")
                mappingRow("R3", "Toggle select mode")
                mappingRow("D-Pad", "Arrow keys / Navigate")
                mappingRow("Left Stick", "Navigate")
                mappingRow("Right Stick", "Scroll / Select text")
                mappingRow("Select", "Return to Launcher")
                mappingRow("Start", "Settings")
            }
            .padding(16)
            .background(panelBackground)
        }
    }

    private var footerView: some View {
        HStack {
            Spacer()

            if controllerManager.isConnected {
                HStack(spacing: 24) {
                    controlHint(key: "B", action: "Back")
                    controlHint(key: "Select", action: "Launcher")
                }
            } else {
                controlHint(key: "Esc", action: "Back")
            }

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.05))
    }

    // MARK: - Helper Views

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .bold, design: .monospaced))
            .foregroundColor(.gray)
            .tracking(1.5)
    }

    private func mappingRow(_ button: String, _ action: String) -> some View {
        HStack {
            Text(button)
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundColor(.cyan)
                .frame(width: 120, alignment: .leading)

            Text(action)
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.white.opacity(0.8))

            Spacer()
        }
    }

    private func controlHint(key: String, action: String) -> some View {
        HStack(spacing: 8) {
            Text(key)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.2))
                .cornerRadius(4)

            Text(action)
                .font(.system(size: 12))
                .foregroundColor(.gray)
        }
    }

    private var panelBackground: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color.white.opacity(0.05))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
    }

    // MARK: - Helpers

    private func timeAgo(_ date: Date) -> String {
        let seconds = Int(-date.timeIntervalSinceNow)
        if seconds < 1 { return "just now" }
        if seconds == 1 { return "1 second ago" }
        if seconds < 60 { return "\(seconds) seconds ago" }
        return "over a minute ago"
    }

    // MARK: - Controller Setup

    private func probeInputs() {
        guard let controller = controllerManager.connectedController else {
            availableInputs = []
            return
        }

        var inputs: [InputInfo] = []
        let profile = controller.physicalInputProfile

        // Add buttons
        for (name, _) in profile.buttons.sorted(by: { $0.key < $1.key }) {
            inputs.append(InputInfo(name: name, type: .button))
        }

        // Add axes
        for (name, _) in profile.axes.sorted(by: { $0.key < $1.key }) {
            inputs.append(InputInfo(name: name, type: .axis))
        }

        // Add dpads
        for (name, _) in profile.dpads.sorted(by: { $0.key < $1.key }) {
            inputs.append(InputInfo(name: name, type: .dpad))
        }

        availableInputs = inputs
    }

    private func setupControllerBindings() {
        // Listen to ALL button presses for the tester
        controllerManager.$lastButtonPress
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { button in
                lastPressedButton = button.rawValue
                lastPressedTime = Date()

                // Handle navigation (but don't ignore for the tester display)
                guard !ignoreControllerInput else { return }

                switch button {
                case .b:
                    onBack()
                case .select:
                    // Select goes all the way back to launcher
                    // This is handled by the coordinator
                    break
                default:
                    break
                }
            }
            .store(in: &controllerCancellables)

        // Listen to directions for the tester
        controllerManager.$lastDirection
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { direction in
                lastPressedButton = "D-Pad \(direction.rawValue)"
                lastPressedTime = Date()
            }
            .store(in: &controllerCancellables)

        // Also show right trigger for voice dictation
        controllerManager.$rightTriggerHeld
            .receive(on: DispatchQueue.main)
            .sink { held in
                if held {
                    lastPressedButton = "R2 (Voice)"
                    lastPressedTime = Date()
                }
            }
            .store(in: &controllerCancellables)
    }
}

/// Badge showing an input name
struct InputBadge: View {
    let input: ControllerSettingsView.InputInfo

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(typeColor)
                .frame(width: 8, height: 8)

            Text(input.name)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.white.opacity(0.8))
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(typeColor.opacity(0.15))
        )
    }

    private var typeColor: Color {
        switch input.type {
        case .button: return .cyan
        case .axis: return .orange
        case .dpad: return .green
        }
    }
}
