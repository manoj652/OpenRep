import Charts
import SwiftData
import SwiftUI

struct HistoryView: View {
    @Query(filter: #Predicate<Workout> { $0.endedAt != nil }, sort: \Workout.startedAt, order: .reverse)
    private var workouts: [Workout]

    @Environment(\.modelContext) private var context
    @AppStorage(WeightUnit.storageKey) private var unit: WeightUnit = .localeDefault

    var body: some View {
        NavigationStack {
            Group {
                if workouts.isEmpty {
                    ContentUnavailableView(
                        "No workouts yet",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Finished workouts show up here, with your weekly volume.")
                    )
                } else {
                    list
                }
            }
            .navigationTitle("History")
            .navigationDestination(for: Workout.self) { WorkoutDetailView(workout: $0) }
        }
    }

    private var list: some View {
        let weeks = WorkoutStats.weeklyVolume(workouts)
        let thisWeek = weeks.last
        return List {
            Section {
                HStack(spacing: 24) {
                    stat("This week", value: "\(thisWeek?.workouts ?? 0)", caption: thisWeek?.workouts == 1 ? "workout" : "workouts")
                    stat("Volume", value: unit.formatVolume(kg: thisWeek?.volumeKg ?? 0), caption: "this week")
                    stat("All time", value: "\(workouts.count)", caption: workouts.count == 1 ? "workout" : "workouts")
                }
                Chart(weeks) { week in
                    BarMark(
                        x: .value("Week", week.weekStart, unit: .weekOfYear),
                        y: .value("Volume", unit.fromKg(week.volumeKg))
                    )
                    .foregroundStyle(Color.accentColor.gradient)
                    .cornerRadius(4)
                }
                .chartYAxisLabel("Volume (\(unit.symbol))")
                .frame(height: 150)
                .padding(.vertical, 4)
            } header: {
                Text("Last 8 weeks")
            }

            ForEach(groupedByMonth) { group in
                Section(group.month.formatted(.dateTime.month(.wide).year())) {
                    ForEach(group.workouts) { workout in
                        NavigationLink(value: workout) {
                            WorkoutRow(workout: workout, unit: unit)
                        }
                    }
                    .onDelete { offsets in
                        for offset in offsets { context.delete(group.workouts[offset]) }
                    }
                }
            }
        }
    }

    private var groupedByMonth: [MonthGroup] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: workouts) {
            calendar.dateInterval(of: .month, for: $0.startedAt)?.start ?? $0.startedAt
        }
        return groups
            .map { MonthGroup(month: $0.key, workouts: $0.value.sorted { $0.startedAt > $1.startedAt }) }
            .sorted { $0.month > $1.month }
    }

    private func stat(_ title: String, value: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline.monospacedDigit())
            Text(caption).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

private struct MonthGroup: Identifiable {
    let month: Date
    let workouts: [Workout]
    var id: Date { month }
}

private struct WorkoutRow: View {
    let workout: Workout
    let unit: WeightUnit

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(workout.name).font(.body.weight(.medium))
                Spacer()
                Text(workout.startedAt.formatted(.dateTime.weekday(.abbreviated).day()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text("\(workout.duration.shortDurationText) · \(WorkoutStats.completedSetCount(workout).counted("set")) · \(unit.formatVolume(kg: WorkoutStats.volumeKg(workout)))")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(workout.orderedEntries.map(\.exerciseName).joined(separator: ", "))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}
