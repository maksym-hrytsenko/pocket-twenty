import TwentyCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var model: TwentyModel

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
            .exitToolbar()
        }
    }

    private func content(now: Date) -> some View {
        VStack(spacing: 20) {
            StatusPill(session: model.session)
                .frame(maxWidth: .infinity, alignment: .leading)

            ringSection(now: now)
                .frame(width: 260, height: 260)
                .padding(.vertical, 8)

            sessionButton(isOn: model.isRunning)

            HStack(spacing: 12) {
                nextWalkCard(now: now)
                todayCard(now: now)
            }
            .fixedSize(horizontal: false, vertical: true)

            if model.authorizationStatus == .denied {
                permissionCard
            }
        }
    }

    // MARK: Ring

    @ViewBuilder
    private func ringSection(now: Date) -> some View {
        if !model.isRunning {
            ringPlaceholder(symbol: "pause.fill", title: Strings.Home.statusPaused, subtitle: Strings.Home.pausedHint)
        } else if let next = model.nextReminder(of: [.eyeBreak, .walkBreak], after: now) {
            countdownRing(next: next, now: now)
        } else {
            ringPlaceholder(symbol: "bell.slash", title: Strings.Home.statusActive, subtitle: Strings.Home.noBreaksHint)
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
                .foregroundStyle(isOn ? Color.primary : Color.black)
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
                    Text(Strings.Home.doneOfTotal(today.total))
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
}

private struct StatusPill: View {
    let session: Session?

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
        session == nil ? Strings.Home.statusPaused : Strings.Home.statusActive
    }

    private var detail: String? {
        session.map { Strings.Home.activeSince(Format.smart($0.startedAt)) }
    }

    private var color: Color {
        session == nil ? Theme.muted : Theme.eye
    }
}
