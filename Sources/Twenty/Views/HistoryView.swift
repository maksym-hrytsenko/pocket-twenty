import Charts
import TwentyCore
import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var model: TwentyModel
    @State private var isConfirmingClear = false

    private var stats: HistoryStats { HistoryStats(calendar: model.calendar) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    summaryTiles
                    weekChart
                    recentList
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(Strings.Stats.title)
            .exitToolbar()
            .toolbar {
                if !model.history.isEmpty {
                    Button(role: .destructive) { isConfirmingClear = true } label: { Image(systemName: "trash") }
                }
            }
            .confirmationDialog(Strings.Stats.clearConfirm, isPresented: $isConfirmingClear, titleVisibility: .visible) {
                Button(Strings.Stats.clear, role: .destructive) { model.clearHistory() }
                Button(Strings.Stats.cancel, role: .cancel) {}
            }
        }
    }

    // MARK: Summary

    private var summaryTiles: some View {
        let now = Date()
        let week = stats.daily(model.history, days: 7, endingAt: now)
        let weekDone = week.reduce(0) { $0 + $1.done }
        let weekTotal = week.reduce(0) { $0 + $1.total }
        let rate = weekTotal == 0 ? Strings.Home.none : "\(Int((Double(weekDone) / Double(weekTotal) * 100).rounded()))%"
        return HStack(spacing: 12) {
            StatTile(title: Strings.Stats.todayDone, value: "\(stats.summary(model.history, on: now).done)", symbol: "checkmark.circle")
            StatTile(title: Strings.Stats.streak, value: Strings.Stats.streakDays(stats.streak(model.history, now: now)), symbol: "flame")
            StatTile(title: Strings.Stats.completion, value: rate, symbol: "percent")
        }
    }

    // MARK: Chart

    private struct ChartPoint: Identifiable {
        let day: Date
        let outcome: ReminderOutcome
        let count: Int
        var id: String { "\(day.timeIntervalSince1970)-\(outcome.rawValue)" }
    }

    private static let outcomeColors: [ReminderOutcome: Color] = [.done: Theme.eye, .skipped: Theme.walk, .missed: Theme.muted]

    private var weekChart: some View {
        let days = stats.daily(model.history, days: 7, endingAt: Date())
        let points = days.flatMap { day in
            [ChartPoint(day: day.day, outcome: .done, count: day.done),
             ChartPoint(day: day.day, outcome: .skipped, count: day.skipped),
             ChartPoint(day: day.day, outcome: .missed, count: day.missed)]
        }
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                Text(Strings.Stats.week)
                    .font(.headline)
                Chart(points) { point in
                    BarMark(
                        x: .value(Strings.Stats.chartAxisDay, point.day, unit: .day),
                        y: .value(Strings.Stats.chartAxisCount, point.count),
                        width: .ratio(0.55)
                    )
                    .foregroundStyle(by: .value(Strings.Stats.chartAxisOutcome, Strings.Stats.outcome(point.outcome)))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .chartForegroundStyleScale(
                    domain: ReminderOutcome.allCases.map(Strings.Stats.outcome),
                    range: ReminderOutcome.allCases.map { Self.outcomeColors[$0] ?? Theme.muted }
                )
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) { value in
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(Strings.weekdayShort(Weekday(of: date, calendar: model.calendar)))
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine().foregroundStyle(Theme.stroke)
                        AxisValueLabel()
                    }
                }
                .chartLegend(position: .bottom, alignment: .leading, spacing: 12)
                .frame(height: 180)
            }
        }
    }

    // MARK: Recent

    @ViewBuilder
    private var recentList: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text(Strings.Stats.recent)
                    .font(.headline)
                if model.history.isEmpty {
                    Text(Strings.Stats.empty)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ForEach(model.history.prefix(30)) { entry in
                        HistoryRow(entry: entry)
                        if entry.id != model.history.prefix(30).last?.id {
                            Divider().overlay(Theme.stroke)
                        }
                    }
                }
            }
        }
    }
}

private struct StatTile: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: symbol)
                    .foregroundStyle(Theme.eye)
                Text(value)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

private struct HistoryRow: View {
    let entry: HistoryEntry

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: entry.kind.symbol)
                .frame(width: 32, height: 32)
                .foregroundStyle(entry.kind.tint)
                .background(Circle().fill(entry.kind.tint.opacity(0.15)))
            VStack(alignment: .leading, spacing: 2) {
                Text(Strings.kindTitle(entry.kind))
                    .font(.subheadline)
                Text(Format.dayTime(entry.scheduledAt))
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Label(Strings.Stats.outcome(entry.outcome), systemImage: outcomeSymbol)
                .font(.caption.weight(.medium))
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var outcomeSymbol: String {
        switch entry.outcome {
        case .done: return "checkmark"
        case .skipped: return "forward.end"
        case .missed: return "questionmark"
        }
    }
}
