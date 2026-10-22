import ReminderCore
import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var isConfirmingReset = false

    var body: some View {
        NavigationStack {
            Form {
                sessionSection
                activeHoursSection
                eyeSection
                walkSection
                activationSection
                reconnectSection
                notificationsSection
                aboutSection
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(Strings.Settings.title)
            .confirmationDialog(Strings.Settings.resetConfirm, isPresented: $isConfirmingReset, titleVisibility: .visible) {
                Button(Strings.Settings.reset, role: .destructive) { model.settings = .default }
                Button(Strings.Stats.cancel, role: .cancel) {}
            }
        }
    }

    // MARK: Sections

    private var sessionSection: some View {
        Section {
            Toggle(Strings.Settings.autoPause, isOn: $model.settings.autoPauseAfterActiveHours)
        } header: {
            Text(Strings.Settings.sessionSection)
        } footer: {
            Text(Strings.Settings.autoPauseFooter)
        }
    }

    private var activeHoursSection: some View {
        Section {
            WeekdayPicker(selection: $model.settings.activeHours.weekdays, allowsEmpty: false)
            DatePicker(Strings.Settings.from, selection: timeBinding(activeHoursStart), displayedComponents: .hourAndMinute)
            DatePicker(Strings.Settings.to, selection: timeBinding(activeHoursEnd), displayedComponents: .hourAndMinute)
        } header: {
            Text(Strings.Settings.activeHoursSection)
        } footer: {
            Text(Strings.Settings.activeHoursFooter)
        }
    }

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
                WeekdayPicker(selection: $model.settings.activation.weekdays, allowsEmpty: true)
                DatePicker(Strings.Settings.time, selection: timeBinding($model.settings.activation.time), displayedComponents: .hourAndMinute)
            }
        } header: {
            Text(Strings.Settings.activationSection)
        } footer: {
            Text(Strings.Settings.activationFooter)
        }
    }

    private var reconnectSection: some View {
        Section {
            Toggle(Strings.Settings.enabled, isOn: $model.settings.reconnect.isEnabled)
            if model.settings.reconnect.isEnabled {
                ValueStepper(title: Strings.Settings.leadDays, value: $model.settings.reconnect.leadDays,
                             range: SettingsLimits.reconnectLeadDays, step: 1, format: Strings.Settings.leadDays)
                DatePicker(Strings.Settings.time, selection: timeBinding($model.settings.reconnect.time), displayedComponents: .hourAndMinute)
                ValueStepper(title: Strings.Settings.fallbackPeriod, value: $model.settings.reconnect.fallbackPeriodDays,
                             range: SettingsLimits.reconnectFallbackDays, step: 1, format: Strings.Settings.days)
                LabeledContent(Strings.Settings.expiry) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(model.signing.map { Format.dayTime($0.expiresAt) } ?? Strings.Settings.expiryUnknown)
                        if let signing = model.signing {
                            Text(signing.source == .provisioningProfile ? Strings.Settings.sourceProfile : Strings.Settings.sourceEstimated)
                                .font(.caption)
                                .foregroundStyle(Theme.textTertiary)
                        }
                    }
                }
            }
        } header: {
            Text(Strings.Settings.reconnectSection)
        } footer: {
            Text(Strings.Settings.reconnectFooter)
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

    private var aboutSection: some View {
        Section(Strings.Settings.aboutSection) {
            LabeledContent(Strings.Settings.version, value: appVersion)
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

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }

    /// Keeps the active window at least 15 minutes long when the start moves past the end.
    private var activeHoursStart: Binding<TimeOfDay> {
        Binding {
            model.settings.activeHours.start
        } set: { newValue in
            model.settings.activeHours.start = newValue
            if model.settings.activeHours.end <= newValue {
                model.settings.activeHours.end = TimeOfDay(minutesSinceMidnightClamped: newValue.minutesSinceMidnight + 60)
            }
        }
    }

    private var activeHoursEnd: Binding<TimeOfDay> {
        Binding {
            model.settings.activeHours.end
        } set: { newValue in
            let minimum = model.settings.activeHours.start.minutesSinceMidnight + 15
            model.settings.activeHours.end = newValue.minutesSinceMidnight >= minimum
                ? newValue
                : TimeOfDay(minutesSinceMidnightClamped: minimum)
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

private extension TimeOfDay {
    init(minutesSinceMidnightClamped minutes: Int) {
        let clamped = min(max(minutes, 0), 23 * 60 + 59)
        self.init(hour: clamped / 60, minute: clamped % 60)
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
    var allowsEmpty: Bool

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Weekday.mondayFirst, id: \.self) { day in
                let isOn = selection.contains(day)
                Button {
                    if isOn {
                        guard allowsEmpty || selection.count > 1 else { return }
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
