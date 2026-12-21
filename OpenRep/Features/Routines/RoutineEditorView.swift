import SwiftData
import SwiftUI

/// Create or edit a routine. Changes are kept in a draft and only saved on "Save".
struct RoutineEditorView: View {
    let routine: Routine?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var items: [DraftItem]
    @State private var showingPicker = false

    struct DraftItem: Identifiable, Equatable {
        let id = UUID()
        var exerciseID: String
        var exerciseName: String
        var sets: Int
        var reps: Int
    }

    init(routine: Routine?) {
        self.routine = routine
        _name = State(initialValue: routine?.name ?? "")
        _items = State(initialValue: (routine?.orderedItems ?? []).map {
            DraftItem(exerciseID: $0.exerciseID, exerciseName: $0.exerciseName, sets: $0.targetSets, reps: $0.targetReps)
        })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Routine name, e.g. Push day", text: $name)
                }

                Section {
                    ForEach($items) { $item in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(item.exerciseName).font(.body.weight(.medium))
                            HStack {
                                Stepper(item.sets.counted("set"), value: $item.sets, in: 1...10)
                            }
                            HStack {
                                Stepper(item.reps.counted("rep"), value: $item.reps, in: 1...50)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .onDelete { items.remove(atOffsets: $0) }
                    .onMove { items.move(fromOffsets: $0, toOffset: $1) }

                    Button {
                        showingPicker = true
                    } label: {
                        Label("Add exercises", systemImage: "plus.circle.fill")
                    }
                } header: {
                    Text("Exercises")
                } footer: {
                    if items.count > 1 { Text("Tap Edit to reorder.") }
                }
            }
            .navigationTitle(routine == nil ? "New routine" : "Edit routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                        dismiss()
                    }
                    .disabled(trimmedName.isEmpty || items.isEmpty)
                }
                ToolbarItem(placement: .bottomBar) {
                    if items.count > 1 { EditButton() }
                }
            }
            .sheet(isPresented: $showingPicker) {
                ExercisePickerView { picked in
                    items.append(contentsOf: picked.map {
                        DraftItem(exerciseID: $0.id, exerciseName: $0.name, sets: 3, reps: 10)
                    })
                }
            }
        }
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func save() {
        let target: Routine
        if let routine {
            target = routine
            for item in routine.items { context.delete(item) }
            routine.items.removeAll()
        } else {
            target = Routine(name: trimmedName)
            context.insert(target)
        }
        target.name = trimmedName
        for (index, draft) in items.enumerated() {
            let item = RoutineItem(
                exerciseID: draft.exerciseID,
                exerciseName: draft.exerciseName,
                order: index,
                targetSets: draft.sets,
                targetReps: draft.reps
            )
            context.insert(item)
            item.routine = target
        }
        try? context.save()
    }
}
