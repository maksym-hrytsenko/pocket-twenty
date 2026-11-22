import TwentyCore
import SwiftUI

/// Closes the module and returns to the Pocket app list (set by `RootView`).
private struct ExitActionKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var exitToHub: () -> Void {
        get { self[ExitActionKey.self] }
        set { self[ExitActionKey.self] = newValue }
    }
}

/// Leading toolbar button that returns to the Pocket app list.
struct ExitToolbar: ViewModifier {
    @Environment(\.exitToHub) private var exitToHub

    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: exitToHub) {
                    Label(Strings.exit, systemImage: "chevron.backward")
                }
            }
        }
    }
}

extension View {
    func exitToolbar() -> some View { modifier(ExitToolbar()) }
}

enum Theme {
    // System (semantic) colors: the hub follows the system light/dark appearance.
    static let background = Color(.systemGroupedBackground)
    static let surface = Color(.secondarySystemGroupedBackground)
    static let stroke = Color(.separator).opacity(0.4)
    static let track = Color(.systemFill)

    static let eye = Color(hex: 0x4FD1C5)
    static let walk = Color(hex: 0xF6AD55)
    static let muted = Color(hex: 0x8B93A7)
    static let warning = Color(hex: 0xF6AD55)
    static let danger = Color(hex: 0xFC8181)

    static let textSecondary = Color.secondary
    static let textTertiary = Color(.tertiaryLabel)

    static let cornerRadius: CGFloat = 22
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Rounded translucent container used across screens.
struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous).stroke(Theme.stroke))
    }
}

/// Circular progress indicator.
struct ProgressRing: View {
    var progress: Double
    var color: Color
    var lineWidth: CGFloat = 14

    var body: some View {
        ZStack {
            Circle().stroke(Theme.track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.45), radius: 12)
                .animation(.easeInOut(duration: 0.4), value: progress)
        }
    }
}

extension ReminderKind {
    var tint: Color {
        switch self {
        case .eyeBreak: return Theme.eye
        case .walkBreak: return Theme.walk
        case .activation, .resumeNeeded: return Theme.muted
        case .reconnect: return Theme.warning
        }
    }

    var symbol: String {
        switch self {
        case .eyeBreak: return "eye"
        case .walkBreak: return "figure.walk"
        case .activation: return "sun.max"
        case .reconnect: return "laptopcomputer.and.iphone"
        case .resumeNeeded: return "pause.circle"
        }
    }
}
