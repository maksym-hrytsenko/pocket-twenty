import ReminderCore
import SwiftUI
import UserNotifications

struct HomeView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    content(now: context.date)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(Strings.Home.title)
        }
    }

    private func content(now: Date) -> some View {
        let status = model.status(at: now)
        return VStack(spacing: 20) {
            StatusPill(status: status)
                .frame(maxWidth: .infinity, alignment: .leading)

            ringSection(status: status, now: now)
                .frame(width: 260, height: 260)
                .padding(.vertical, 8)

            sessionButton(isOn: status != .paused)

            HStack(spacing: 12) {
                nextWalkCard(now: now)
                todayCard(now: now)
            }
            .fixedSize(horizontal: false, vertical: true)

            if model.authorizationStatus == .denied {
                permissionCard
            }
            if let signing = model.signing, model.settings.reconnect.isEnabled {
                reconnectCard(signing: signing, now: now)
            }
        }
    }

    // MARK: Ring

    @ViewBuilder
    private func ringSection(status: SessionStatus, now: Date) -> some View {
        switch status {
        case .paused:
            ringPlaceholder(symbol: "pause.fill", title: Strings.Home.statusPaused, subtitle: Strings.Home.pausedHint)
        case .waiting(let nextStart):
            ringPlaceholder(symbol: "moon.stars.fill", title: Strings.Home.statusWaiting,
                            subtitle: Strings.Home.startsAt(Format.smart(nextStart, now: now, calendar: model.calendar)))
        case .active:
            if let next = model.nextReminder(of: [.eyeBreak, .walkBreak], after: now) {
                countdownRing(next: next, now: now)
            } else {
                ringPlaceholder(symbol: "bell.slash", title: Strings.Home.statusActive, subtitle: Strings.Home.noBreaksHint)
            }
        }
    }

    private func countdownRing(next: PlannedReminder, now: Date) -> some View {
        let remaining = next.fireDate.timeIntervalSince(now)
        let interval = model.interval(of: next.kind)
        return ZStack {
            ProgressRing(progress: 1 - remaining / interval, color: next.kind.tint, lineWidth: 16)
            VStack(spacing: 6) {
                Image(systemName: next.kind.symbol)
                    .font(.title2)
                    .foregroundStyle(next.kind.tint)
                Text(Format.countdown(remaining))
                    .font(.system(size: 52, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(next.kind == .walkBreak ? Strings.Home.untilWalkBreak : Strings.Home.untilEyeBreak)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    private func ringPlaceholder(symbol: String, title: String, subtitle: String) -> some View {
        ZStack {
            ProgressRing(progress: 0, color: Theme.muted, lineWidth: 16)
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.textSecondary)
                Text(title)
                    .font(.title3.weight(.semibold))
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
            }
        }
    }

    // MARK: Controls

    private func sessionButton(isOn: Bool) -> some View {
        Button {
            withAnimation(.snappy) { isOn ? model.pause() : model.start() }
        } label: {
            Label(isOn ? Strings.Home.pause : Strings.Home.start, systemImage: isOn ? "pause.fill" : "play.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .foregroundStyle(isOn ? Color.white : Color.black)
                .background(
                    Capsule().fill(isOn ? AnyShapeStyle(Theme.surface) : AnyShapeStyle(Theme.eye.gradient))
                )
                .overlay(Capsule().stroke(isOn ? Theme.stroke : .clear))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact, trigger: isOn)
    }

    // MARK: Cards

    private func nextWalkCard(now: Date) -> some View {
        let next = model.nextReminder(of: [.walkBreak], after: now)
        return Card {
            VStack(alignment: .leading, spacing: 8) {
                Label(Strings.Home.nextWalk, systemImage: ReminderKind.walkBreak.symbol)
                    .font(.subheadline)
                    .foregroundStyle(Theme.walk)
                Text(next.map { Format.time($0.fireDate) } ?? Strings.Home.none)
                    .font(.title2.weight(.semibold))
                    .monospacedDigit()
                if let next, !model.calendar.isDate(next.fireDate, inSameDayAs: now) {
                    Text(Format.day(next.fireDate))
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private func todayCard(now: Date) -> some View {
        let today = HistoryStats(calendar: model.calendar).summary(model.history, on: now)
        return Card {
            VStack(alignment: .leading, spacing: 8) {
                Label(Strings.Home.today, systemImage: "checkmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(Theme.eye)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(today.done)")
                        .font(.title2.weight(.semibold))
                    Text("/ \(today.total) \(Strings.Home.doneLabel)")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private var permissionCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                Label(Strings.Home.notificationsOff, systemImage: "bell.slash.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.danger)
                Text(Strings.Home.notificationsOffHint)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                Button(Strings.Home.openSettings) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.footnote.weight(.semibold))
            }
        }
    }

    private func reconnectCard(signing: SigningInfo, now: Date) -> some View {
        let daysLeft = model.calendar.dateComponents([.day], from: model.calendar.startOfDay(for: now),
                                                     to: model.calendar.startOfDay(for: signing.expiresAt)).day ?? 0
        let isUrgent = daysLeft <= max(1, model.settings.reconnect.leadDays)
        return Card {
            VStack(alignment: .leading, spacing: 6) {
                Label(Strings.Home.buildValidUntil, systemImage: ReminderKind.reconnect.symbol)
                    .font(.subheadline)
                    .foregroundStyle(isUrgent ? Theme.warning : Theme.textSecondary)
                HStack(alignment: .firstTextBaseline) {
                    Text(Format.dayTime(signing.expiresAt))
                        .font(.headline)
                    Text(Strings.Home.daysLeft(daysLeft))
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                    if signing.source == .estimated {
                        Text("(\(Strings.Home.estimated))")
                            .font(.footnote)
                            .foregroundStyle(Theme.textTertiary)
                    }
                }
                if isUrgent {
                    Text(Strings.Home.reconnectSoon)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }
}

private struct StatusPill: View {
    let status: SessionStatus

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
                .shadow(color: color, radius: 4)
            Text(title)
                .font(.subheadline.weight(.medium))
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Capsule().fill(Theme.surface))
    }

    private var title: String {
        switch status {
        case .paused: return Strings.Home.statusPaused
        case .active: return Strings.Home.statusActive
        case .waiting: return Strings.Home.statusWaiting
        }
    }

    private var detail: String? {
        if case .active(let until?) = status { return Strings.Home.activeUntil(Format.time(until)) }
        return nil
    }

    private var color: Color {
        switch status {
        case .paused: return Theme.muted
        case .active: return Theme.eye
        case .waiting: return Theme.walk
        }
    }
}
