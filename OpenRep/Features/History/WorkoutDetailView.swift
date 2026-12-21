import SwiftData
import SwiftUI

struct WorkoutDetailView: View {
    @Bindable var workout: Workout

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(WeightUnit.storageKey) private var unit: WeightUnit = .localeDefault

    @State private var savedAsRoutine = false
    @State private var confirmingDelete = false

    var body: some View {
        List {
            Section {
                TextField("Name", text: $workout.name)
                LabeledContent("Date", value: workout.startedAt.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("Duration", value: workout.duration.shortDurationText)
                LabeledContent("Sets", value: "\(WorkoutStats.completedSetCount(workout))")
                LabeledContent("Volume", value: unit.formatVolume(kg: WorkoutStats.volumeKg(workout)))
            }

            ForEach(workout.orderedEntries) { entry in
                Section {
                    ForEach(Array(entry.completedSets.enumerated()), id: \.element.persistentModelID) { index, set in
                        HStack {
                            Text("Set \(index + 1)").foregroundStyle(.secondary)
                            Spacer()
                            Text("\(unit.format(kg: set.weightKg)) × \(set.reps)")
                                .monospacedDigit()
                        }
                    }
                } header: {
                    Text(entry.exerciseName)
                } footer: {
                    let best = WorkoutStats.bestEstimatedOneRepMax(entry)
                    if best > 0 {
                        Text("Best estimated 1-rep max: \(unit.format(kg: best))")
                    }
                }
            }

            Section("Notes") {
                TextField("How did it go?", text: $workout.notes, axis: .vertical)
                    .lineLimit(1...6)
            }

            Section {
                Button {
                    WorkoutActions.saveAsRoutine(workout, in: context)
                    savedAsRoutine = true
                } label: {
                    Label(savedAsRoutine ? "Saved as a routine" : "Save as routine", systemImage: "square.and.arrow.down")
                }
                .disabled(savedAsRoutine)

                Button("Delete workout", role: .destructive) { confirmingDelete = true }
            }
        }
        .navigationTitle(workout.name)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this workout?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                context.delete(workout)
                dismiss()
            }
        } message: {
            Text("This can't be undone.")
        }
    }
}
