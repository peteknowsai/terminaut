import SwiftUI
import Combine

/// Settings menu categories
enum SettingsCategory: String, CaseIterable, Identifiable {
    case controller = "Controller"
    case projects = "Projects"
    case about = "About"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .controller: return "gamecontroller.fill"
        case .projects: return "folder.fill"
        case .about: return "info.circle.fill"
        }
    }

    var description: String {
        switch self {
        case .controller: return "Test buttons, view inputs, configure mappings"
        case .projects: return "Manage project folders and scanning"
        case .about: return "Version info and credits"
        }
    }
}

/// Main settings view with category list
struct TerminautSettingsView: View {
    @ObservedObject var controllerManager = GameControllerManager.shared
    @State private var selectedIndex: Int = 0
    @State private var activeCategory: SettingsCategory? = nil
    @State private var controllerCancellables = Set<AnyCancellable>()
    @State private var ignoreControllerInput: Bool = true

    var onBack: () -> Void

    private let categories = SettingsCategory.allCases

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let category = activeCategory {
                // Show submenu
                switch category {
                case .controller:
                    ControllerSettingsView(
                        onBack: { activeCategory = nil }
                    )
                    .transition(.move(edge: .trailing))
                case .projects:
                    ProjectsSettingsView(
                        onBack: { activeCategory = nil }
                    )
                    .transition(.move(edge: .trailing))
                case .about:
                    AboutSettingsView(
                        onBack: { activeCategory = nil }
                    )
                    .transition(.move(edge: .trailing))
                }
            } else {
                // Show main menu
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("SETTINGS")
                            .font(.system(size: 48, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                        Spacer()
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 40)
                    .padding(.bottom, 20)

                    // Category list
                    VStack(spacing: 12) {
                        ForEach(Array(categories.enumerated()), id: \.element.id) { index, category in
                            SettingsMenuItem(
                                category: category,
                                isSelected: index == selectedIndex
                            )
                            .onTapGesture {
                                selectedIndex = index
                                activeCategory = category
                            }
                        }
                    }
                    .padding(.horizontal, 40)

                    Spacer()

                    // Footer
                    footerView
                }
                .transition(.move(edge: .leading))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: activeCategory)
        .onAppear {
            setupControllerBindings()
            // Ignore input briefly to prevent stale events
            ignoreControllerInput = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                ignoreControllerInput = false
            }
        }
        .onDisappear {
            controllerCancellables.removeAll()
        }
    }

    private var footerView: some View {
        HStack {
            Spacer()

            if controllerManager.isConnected {
                HStack(spacing: 24) {
                    controlHint(key: "D-Pad", action: "Navigate")
                    controlHint(key: "A", action: "Select")
                    controlHint(key: "B", action: "Back")
                    controlHint(key: "Select", action: "Launcher")
                }
            } else {
                HStack(spacing: 24) {
                    controlHint(key: "Arrows", action: "Navigate")
                    controlHint(key: "Enter", action: "Select")
                    controlHint(key: "Esc", action: "Back")
                }
            }

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.05))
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

    // MARK: - Controller Handling

    private func setupControllerBindings() {
        // Handle D-pad directions
        controllerManager.$lastDirection
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [self] direction in
                guard !ignoreControllerInput else { return }
                guard activeCategory == nil else { return } // Let submenu handle it

                switch direction {
                case .up:
                    selectedIndex = max(0, selectedIndex - 1)
                case .down:
                    selectedIndex = min(categories.count - 1, selectedIndex + 1)
                default:
                    break
                }
            }
            .store(in: &controllerCancellables)

        // Handle button presses
        controllerManager.$lastButtonPress
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [self] button in
                guard !ignoreControllerInput else { return }
                guard activeCategory == nil else { return } // Let submenu handle it

                switch button {
                case .a:
                    activeCategory = categories[selectedIndex]
                case .b:
                    onBack()
                case .select:
                    onBack() // Select always goes to launcher
                default:
                    break
                }
            }
            .store(in: &controllerCancellables)
    }
}

/// Individual menu item row
struct SettingsMenuItem: View {
    let category: SettingsCategory
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: category.icon)
                .font(.system(size: 24))
                .foregroundColor(isSelected ? .cyan : .gray)
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(category.rawValue)
                    .font(.system(size: 20, weight: .semibold, design: .monospaced))
                    .foregroundColor(isSelected ? .white : .gray)

                Text(category.description)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.7))
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 16))
                .foregroundColor(isSelected ? .cyan : .gray.opacity(0.5))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.cyan.opacity(0.1) : Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isSelected ? Color.cyan.opacity(0.5) : Color.clear, lineWidth: 2)
                )
        )
    }
}

// MARK: - Placeholder Views

struct ProjectsSettingsView: View {
    var onBack: () -> Void

    var body: some View {
        VStack {
            Text("Projects Settings")
                .font(.system(size: 32, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
            Text("Coming soon...")
                .foregroundColor(.gray)
            Spacer()
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

struct AboutSettingsView: View {
    @ObservedObject var controllerManager = GameControllerManager.shared
    @State private var controllerCancellables = Set<AnyCancellable>()
    @State private var ignoreControllerInput: Bool = true
    @State private var selectedAction: Int = 0  // 0 = Restart

    var onBack: () -> Void

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "v\(version).\(build)"
    }

    var body: some View {
        VStack(spacing: 20) {
            // Back button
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

            Spacer()

            Text("TERMINAUT")
                .font(.system(size: 48, weight: .bold, design: .monospaced))
                .foregroundColor(.white)

            Text(appVersion)
                .font(.system(size: 24, design: .monospaced))
                .foregroundColor(.orange)

            Text("A Ghostty fork for hands-free Claude Code")
                .font(.system(size: 16, design: .monospaced))
                .foregroundColor(.gray)

            Spacer()

            // Restart button (controller-selectable)
            Button(action: restartApp) {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 20))
                    Text("Restart Terminaut")
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.orange.opacity(0.3))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.cyan, lineWidth: 2)  // Always highlighted since it's the only action
                        )
                )
            }
            .buttonStyle(.plain)

            Text("Press A to restart")
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.cyan)

            Spacer()

            // Footer
            footerView
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .onAppear {
            setupControllerBindings()
            ignoreControllerInput = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                ignoreControllerInput = false
            }
        }
        .onDisappear {
            controllerCancellables.removeAll()
        }
    }

    private var footerView: some View {
        HStack {
            Spacer()
            if controllerManager.isConnected {
                HStack(spacing: 24) {
                    controlHint(key: "A", action: "Restart")
                    controlHint(key: "B", action: "Back")
                    controlHint(key: "Select", action: "Launcher")
                }
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.05))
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

    private func setupControllerBindings() {
        controllerManager.$lastButtonPress
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { button in
                guard !ignoreControllerInput else { return }

                switch button {
                case .a:
                    restartApp()
                case .b:
                    onBack()
                case .select:
                    TerminautCoordinator.shared.returnToLauncher()
                default:
                    break
                }
            }
            .store(in: &controllerCancellables)
    }

    private func restartApp() {
        guard let appPath = Bundle.main.bundlePath as String? else { return }

        let task = Process()
        task.launchPath = "/bin/sh"
        task.arguments = ["-c", "sleep 0.5 && open \"\(appPath)\""]
        try? task.run()

        // Force quit without any confirmation dialog
        exit(0)
    }
}
