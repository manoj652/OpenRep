import SwiftData
import SwiftUI

/// Workout tab: shows the workout in progress, or lets you start one.
struct WorkoutHomeView: View {
    @Query(filter: #Predicate<Workout> { $0.endedAt == nil }, sort: \Workout.startedAt, order: .reverse)
    private var activeWorkouts: [Workout]

    var body: some View {
        NavigationStack {
            if let workout = activeWorkouts.first {
                ActiveWorkoutView(workout: workout)
            } else {
                StartWorkoutView()
            }
        }
    }
}

private struct StartWorkoutView: View {
    @Environment(\.modelContext) private var context
    @Environment(ExerciseCatalog.self) private var catalog
    @Query(sort: \Routine.createdAt, order: .reverse) private var routines: [Routine]

    @State private var editingRoutine: Routine?
    @State private var creatingRoutine = false

    var body: some View {
        List {
            Section {
                Button {
                    WorkoutActions.startWorkout(in: context)
                } label: {
                    Label("Start an empty workout", systemImage: "play.fill")
                        .font(.headline)
                }
            }

            Section {
                if routines.isEmpty {
                    Text("Save the workouts you repeat as routines, then start them with one tap.")
                        .foregroundStyle(.secondary)
                }
                ForEach(routines) { routine in
                    RoutineRow(routine: routine) {
                        WorkoutActions.startWorkout(from: routine, catalog: catalog, in: context)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { editingRoutine = routine }
                    .swipeActions {
                        Button(role: .destructive) {
                            context.delete(routine)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            } header: {
                HStack {
                    Text("Routines")
                    Spacer()
                    Button("New") { creatingRoutine = true }
                        .font(.subheadline)
                        .textCase(nil)
                }
            }
        }
        .navigationTitle("Workout")
        .sheet(isPresented: $creatingRoutine) {
            RoutineEditorView(routine: nil)
        }
        .sheet(item: $editingRoutine) { routine in
            RoutineEditorView(routine: routine)
        }
    }
}

private struct RoutineRow: View {
    let routine: Routine
    let onStart: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(routine.name).font(.body.weight(.medium))
                Text(routine.orderedItems.map(\.exerciseName).joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            Button("Start", action: onStart)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
        }
    }
}
