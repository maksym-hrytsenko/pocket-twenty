import TwentyCore
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: TwentyModel
    @State private var isConfirmingReset = false

    var body: some View {
        NavigationStack {
            Form {
                activationSection
                eyeSection
                walkSection
                notificationsSection
                resetSection
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(Strings.Settings.title)
            .exitToolbar()
            .confirmationDialog(Strings.Settings.resetConfirm, isPresented: $isConfirmingReset, titleVisibility: .visible) {
                Button(Strings.Settings.reset, role: .destructive) { model.settings = .default }
                Button(Strings.Stats.cancel, role: .cancel) {}
            }
        }
    }

    // MARK: Sections

    private var eyeSection: some View {
        Section(Strings.Settings.eyeSection) {
            Toggle(Strings.Settings.enabled, isOn: $model.settings.eyeBreak.isEnabled)
            if model.settings.eyeBreak.isEnabled {
                ValueStepper(title: Strings.Settings.every, value: $model.settings.eyeBreak.intervalMinutes,
                             range: SettingsLimits.eyeIntervalMinutes, step: 5, format: Strings.Settings.minutes)
                ValueStepper(title: Strings.Settings.distance, value: $model.settings.eyeBreak.distanceMeters,
                             range: SettingsLimits.eyeDistanceMeters, step: 5, format: Strings.Settings.meters)
                ValueStepper(title: Strings.Settings.duration, value: $model.settings.eyeBreak.durationSeconds,
                             range: SettingsLimits.eyeDurationSeconds, step: 5, format: Strings.Settings.seconds)
            }
        }
    }

    private var walkSection: some View {
        Section(Strings.Settings.walkSection) {
            Toggle(Strings.Settings.enabled, isOn: $model.settings.walkBreak.isEnabled)
            if model.settings.walkBreak.isEnabled {
                ValueStepper(title: Strings.Settings.every, value: $model.settings.walkBreak.intervalMinutes,
                             range: SettingsLimits.walkIntervalMinutes, step: 15, format: Strings.Settings.minutes)
                ValueStepper(title: Strings.Settings.duration, value: $model.settings.walkBreak.durationMinutes,
                             range: SettingsLimits.walkDurationMinutes, step: 1, format: Strings.Settings.minutes)
            }
        }
    }

    private var activationSection: some View {
        Section {
            Toggle(Strings.Settings.enabled, isOn: $model.settings.activation.isEnabled)
            if model.settings.activation.isEnabled {
                WeekdayPicker(selection: $model.settings.activation.weekdays)
                DatePicker(Strings.Settings.time, selection: timeBinding($model.settings.activation.time), displayedComponents: .hourAndMinute)
            }
        } header: {
            Text(Strings.Settings.activationSection)
        } footer: {
            Text(Strings.Settings.activationFooter)
        }
    }

    private var notificationsSection: some View {
        Section {
            LabeledContent(Strings.Settings.permission, value: permissionText)
            if model.authorizationStatus == .denied {
                Button(Strings.Settings.openSystemSettings) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
            LabeledContent(Strings.Settings.pending, value: "\(model.plan.count)")
            Button(Strings.Settings.test) {
                Task { await model.sendTestNotification() }
            }
        } header: {
            Text(Strings.Settings.notificationsSection)
        } footer: {
            Text(Strings.Settings.testFooter)
        }
    }

    private var resetSection: some View {
        Section(Strings.Settings.resetSection) {
            Button(Strings.Settings.reset, role: .destructive) { isConfirmingReset = true }
        }
    }

    // MARK: Helpers

    private var permissionText: String {
        switch model.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return Strings.Settings.permissionGranted
        case .denied: return Strings.Settings.permissionDenied
        default: return Strings.Settings.permissionUnknown
        }
    }

    private func timeBinding(_ time: Binding<TimeOfDay>) -> Binding<Date> {
        let calendar = model.calendar
        return Binding {
            time.wrappedValue.date(on: Date(), calendar: calendar)
        } set: { date in
            time.wrappedValue = TimeOfDay(date: date, calendar: calendar)
        }
    }
}

// MARK: - Components

/// Stepper row with the current value on the trailing side.
private struct ValueStepper: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int
    let format: (Int) -> String

    var body: some View {
        Stepper(value: $value, in: range, step: step) {
            HStack {
                Text(title)
                Spacer()
                Text(format(value))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

/// Row of round weekday toggles, Monday first.
struct WeekdayPicker: View {
    @Binding var selection: Set<Weekday>

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Weekday.mondayFirst, id: \.self) { day in
                let isOn = selection.contains(day)
                Button {
                    if isOn {
                        selection.remove(day)
                    } else {
                        selection.insert(day)
                    }
                } label: {
                    Text(Strings.weekdayShort(day))
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .foregroundStyle(isOn ? Color.black : Theme.textSecondary)
                        .background(Circle().fill(isOn ? Theme.eye : Theme.surface))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}
