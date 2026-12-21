import Charts
import SwiftData
import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise

    @Environment(FavoritesStore.self) private var favorites
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @AppStorage(WeightUnit.storageKey) private var unit: WeightUnit = .localeDefault
    #if DEBUG
    @AppStorage("showDevPreviews") private var showDevPreviews = false
    #endif

    @Query private var entries: [WorkoutEntry]

    init(exercise: Exercise) {
        self.exercise = exercise
        let id = exercise.id
        _entries = Query(filter: #Predicate<WorkoutEntry> { $0.exerciseID == id })
    }

    /// Finished sessions with at least one completed set, newest first.
    private var sessions: [WorkoutEntry] {
        entries
            .filter { $0.workout?.endedAt != nil && !$0.completedSets.isEmpty }
            .sorted { ($0.workout?.startedAt ?? .distantPast) > ($1.workout?.startedAt ?? .distantPast) }
    }

    var body: some View {
        List {
            #if DEBUG
            if showDevPreviews, let poster = exercise.poster {
                Section {
                    AsyncImage(url: poster) { image in
                        image.resizable().scaledToFit()
                    } placeholder: {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 160)
                    }
                } footer: {
                    Text("Watermarked MoveKit preview, for development only. Never shown in release builds.")
                }
            }
            #endif

            if !exercise.aliases.isEmpty {
                Section("Also called") {
                    FlowLayout { ForEach(exercise.aliases, id: \.self) { Chip(text: $0) } }
                        .padding(.vertical, 4)
                }
            }

            Section("Muscles") {
                if !exercise.primaryMuscles.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Primary").font(.caption).foregroundStyle(.secondary)
                        FlowLayout { ForEach(exercise.primaryMuscles, id: \.self) { Chip(text: $0, prominent: true) } }
                    }
                    .padding(.vertical, 4)
                }
                if !exercise.secondaryMuscles.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Secondary").font(.caption).foregroundStyle(.secondary)
                        FlowLayout { ForEach(exercise.secondaryMuscles, id: \.self) { Chip(text: $0) } }
                    }
                    .padding(.vertical, 4)
                }
            }

            Section("Details") {
                if !exercise.equipment.isEmpty {
                    LabeledContent("Equipment", value: exercise.equipment.joined(separator: ", "))
                }
                if !exercise.movementPattern.isEmpty {
                    LabeledContent("Movement", value: exercise.movementPattern.joined(separator: ", "))
                }
                if let level = exercise.difficulty {
                    LabeledContent("Difficulty") { DifficultyBadge(level: level) }
                }
                if let mechanic = exercise.mechanic {
                    LabeledContent("Mechanic", value: mechanic.capitalized)
                }
                if let force = exercise.forceType {
                    LabeledContent("Force", value: force.capitalized)
                }
                LabeledContent("Sides", value: exercise.isUnilateral ? "One side at a time" : "Both sides")
                if let met = exercise.met {
                    LabeledContent("MET (effort)", value: met.formatted(.number.precision(.fractionLength(0...1))))
                }
            }

            historySection

            Section {
                if let url = exercise.url {
                    Link(destination: url) {
                        Label("See the movement on MoveKit", systemImage: "safari")
                    }
                }
            } footer: {
                MoveKitAttribution()
            }
        }
        .navigationTitle(exercise.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    favorites.toggle(exercise.id)
                } label: {
                    Image(systemName: favorites.contains(exercise.id) ? "star.fill" : "star")
                }
                .accessibilityLabel(favorites.contains(exercise.id) ? "Remove from favourites" : "Add to favourites")
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: addToWorkout) {
                Label("Add to workout", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding()
            .background(.bar)
        }
    }

    @ViewBuilder
    private var historySection: some View {
        let list = sessions
        Section("Your history") {
            if list.isEmpty {
                Text("No sets logged yet. Your best lifts and progress will show here.")
                    .foregroundStyle(.secondary)
            } else {
                let best = list.map(WorkoutStats.bestEstimatedOneRepMax).max() ?? 0
                let heaviest = list.flatMap(\.completedSets).map(\.weightKg).max() ?? 0
                if best > 0 {
                    LabeledContent("Best estimated 1-rep max", value: unit.format(kg: best))
                    LabeledContent("Heaviest set", value: unit.format(kg: heaviest))
                }
                LabeledContent("Sessions", value: "\(list.count)")

                let points: [ProgressPoint] = list.reversed().compactMap { entry in
                    guard let date = entry.workout?.startedAt else { return nil }
                    let value = WorkoutStats.bestEstimatedOneRepMax(entry)
                    return value > 0 ? ProgressPoint(date: date, value: unit.fromKg(value)) : nil
                }
                if points.count >= 2 {
                    Chart(points) { point in
                        LineMark(x: .value("Date", point.date), y: .value("Est. 1RM", point.value))
                        PointMark(x: .value("Date", point.date), y: .value("Est. 1RM", point.value))
                    }
                    .chartYAxisLabel("Est. 1RM (\(unit.symbol))")
                    .frame(height: 160)
                    .padding(.vertical, 4)
                }

                ForEach(Array(list.prefix(5))) { entry in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.workout?.startedAt.formatted(date: .abbreviated, time: .omitted) ?? "")
                            .font(.subheadline.weight(.medium))
                        Text(entry.completedSets.map { "\(unit.format(kg: $0.weightKg, includeUnit: false))×\($0.reps)" }
                            .joined(separator: "  "))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func addToWorkout() {
        let workout = WorkoutActions.activeWorkout(in: context) ?? WorkoutActions.startWorkout(in: context)
        WorkoutActions.add(exercise, to: workout, in: context)
        router.selectedTab = .workout
    }
}

private struct ProgressPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}
