import ReminderCore
import SwiftUI

/// Break timer shown after tapping a break notification.
struct BreakView: View {
    let kind: ReminderKind
    let settings: AppSettings
    let onFinish: (ReminderOutcome) -> Void

    @State private var startedAt = Date()

    private var duration: TimeInterval {
        kind == .walkBreak
            ? TimeInterval(settings.walkBreak.durationMinutes * 60)
            : TimeInterval(settings.eyeBreak.durationSeconds)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let remaining = max(0, duration - context.date.timeIntervalSince(startedAt))
            VStack(spacing: 20) {
                Text(kind == .walkBreak ? Strings.Break.walkTitle : Strings.Break.eyeTitle)
                    .font(.title2.weight(.semibold))
                    .padding(.top, 24)

                ZStack {
                    ProgressRing(progress: 1 - remaining / duration, color: kind.tint, lineWidth: 12)
                    Text(remaining > 0 ? Format.countdown(remaining) : "✓")
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
                .frame(width: 150, height: 150)

                Text(remaining > 0 ? hint : Strings.Break.finished)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 12) {
                    Button(Strings.Break.skip) { onFinish(.skipped) }
                        .buttonStyle(.bordered)
                    Button(Strings.Break.done) { onFinish(.done) }
                        .buttonStyle(.borderedProminent)
                        .tint(kind.tint)
                }
                .controlSize(.large)
                .sensoryFeedback(.success, trigger: remaining == 0)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }

    private var hint: String {
        kind == .walkBreak
            ? Strings.Break.walkHint(minutes: settings.walkBreak.durationMinutes)
            : Strings.Break.eyeHint(meters: settings.eyeBreak.distanceMeters)
    }
}
