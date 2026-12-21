import SwiftData
import SwiftUI
import UIKit

struct ActiveWorkoutView: View {
    @Bindable var workout: Workout

    @Environment(\.modelContext) private var context
    @Environment(RestTimer.self) private var restTimer
    @Environment(AppRouter.self) private var router
    @AppStorage(WeightUnit.storageKey) private var unit: WeightUnit = .localeDefault
    @AppStorage(RestTimer.storageKey) private var restSeconds = RestTimer.defaultSeconds

    @State private var showingPicker = false
    @State private var confirmingFinish = false
    @State private var confirmingDiscard = false
    @State private var nothingCompleted = false

    var body: some View {
        List {
            Section {
                TextField("Workout name", text: $workout.name)
                    .font(.title3.weight(.semibold))
                TimelineView(.periodic(from: workout.startedAt, by: 1)) { timeline in
                    HStack(spacing: 16) {
                        Label(timeline.date.timeIntervalSince(workout.startedAt).clockText, systemImage: "timer")
                        Label(WorkoutStats.completedSetCount(workout).counted("set"), systemImage: "checkmark.circle")
                        Label(unit.formatVolume(kg: WorkoutStats.volumeKg(workout)), systemImage: "scalemass")
                    }
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
            }

            ForEach(workout.orderedEntries) { entry in
                EntrySection(entry: entry, workout: workout, unit: unit) { set in
                    if set.isCompleted { restTimer.start(seconds: restSeconds) }
                }
            }

            Section {
                Button {
                    showingPicker = true
                } label: {
                    Label("Add exercises", systemImage: "plus.circle.fill")
                }
                TextField("Notes", text: $workout.notes, axis: .vertical)
                    .lineLimit(1...4)
            }

            Section {
                Button("Discard workout", role: .destructive) { confirmingDiscard = true }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Finish") {
                    if WorkoutStats.completedSetCount(workout) == 0 {
                        nothingCompleted = true
                    } else {
                        confirmingFinish = true
                    }
                }
                .fontWeight(.semibold)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if restTimer.isRunning { RestTimerBar() }
        }
        .task(id: restTimer.endDate) {
            guard let end = restTimer.endDate else { return }
            let delay = end.timeIntervalSinceNow
            if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
            guard !Task.isCancelled, restTimer.endDate == end else { return }
            restTimer.finish()
        }
        .sensoryFeedback(.success, trigger: restTimer.finishedCount)
        .sheet(isPresented: $showingPicker) {
            ExercisePickerView { picked in
                for exercise in picked {
                    WorkoutActions.add(exercise, to: workout, in: context)
                }
            }
        }
        .confirmationDialog("Finish this workout?", isPresented: $confirmingFinish, titleVisibility: .visible) {
            Button("Finish and save") {
                restTimer.stop()
                if WorkoutActions.finish(workout, in: context) {
                    router.selectedTab = .history
                }
            }
        } message: {
            Text("Sets you didn't tick are left out.")
        }
        .confirmationDialog("Discard this workout?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) {
                restTimer.stop()
                WorkoutActions.discard(workout, in: context)
            }
        } message: {
            Text("Nothing from this session will be saved.")
        }
        .alert("No sets ticked yet", isPresented: $nothingCompleted) {
            Button("Keep going", role: .cancel) {}
            Button("Discard workout", role: .destructive) {
                restTimer.stop()
                WorkoutActions.discard(workout, in: context)
            }
        } message: {
            Text("Tick the sets you've done before finishing.")
        }
    }
}

private struct EntrySection: View {
    @Bindable var entry: WorkoutEntry
    let workout: Workout
    let unit: WeightUnit
    let onToggle: (SetLog) -> Void

    @Environment(\.modelContext) private var context
    @State private var previous: [SetLog] = []

    var body: some View {
        Section {
            HStack {
                Text("Set").frame(width: 32, alignment: .leading)
                Text("Previous").frame(maxWidth: .infinity, alignment: .leading)
                Text(unit.symbol).frame(width: 70)
                Text("Reps").frame(width: 56)
                Image(systemName: "checkmark").frame(width: 36)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

            ForEach(Array(entry.orderedSets.enumerated()), id: \.element.persistentModelID) { index, set in
                SetRow(
                    number: index + 1,
                    set: set,
                    previous: index < previous.count ? previous[index] : nil,
                    unit: unit,
                    onToggle: onToggle
                )
            }
            .onDelete { offsets in
                let sets = entry.orderedSets
                for offset in offsets where offset < sets.count {
                    WorkoutActions.delete(sets[offset], in: context)
                }
            }

            Button {
                WorkoutActions.addSet(to: entry, in: context)
            } label: {
                Label("Add set", systemImage: "plus")
                    .font(.subheadline)
            }
        } header: {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.exerciseName)
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                    if let muscle = entry.primaryMuscle {
                        Text(muscle).font(.caption)
                    }
                }
                .textCase(nil)
                Spacer()
                Menu {
                    Button(role: .destructive) {
                        WorkoutActions.remove(entry, in: context)
                    } label: {
                        Label("Remove exercise", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .imageScale(.large)
                }
                .accessibilityLabel("Exercise options")
            }
        }
        .onAppear {
            previous = WorkoutActions.previousSets(for: entry.exerciseID, excluding: workout, in: context)
        }
    }
}

private struct SetRow: View {
    let number: Int
    @Bindable var set: SetLog
    let previous: SetLog?
    let unit: WeightUnit
    let onToggle: (SetLog) -> Void

    var body: some View {
        HStack {
            Text("\(number)")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .frame(width: 32, alignment: .leading)
            Text(previousText)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            NumberField(placeholder: "0", value: weightBinding)
                .frame(width: 70)
                .textFieldStyle(.roundedBorder)
            NumberField(placeholder: "0", value: repsBinding, allowsDecimal: false)
                .frame(width: 56)
                .textFieldStyle(.roundedBorder)
            Button {
                set.isCompleted.toggle()
                set.completedAt = set.isCompleted ? .now : nil
                onToggle(set)
            } label: {
                Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                    .imageScale(.large)
                    .foregroundStyle(set.isCompleted ? Color.green : Color.secondary)
            }
            .buttonStyle(.borderless)
            .frame(width: 36)
            .accessibilityLabel(set.isCompleted ? "Mark set \(number) not done" : "Mark set \(number) done")
        }
        .listRowBackground(set.isCompleted ? Color.green.opacity(0.08) : nil)
        .sensoryFeedback(.selection, trigger: set.isCompleted)
    }

    private var previousText: String {
        guard let previous else { return "–" }
        return "\(unit.format(kg: previous.weightKg, includeUnit: false))×\(previous.reps)"
    }

    private var weightBinding: Binding<Double> {
        Binding(
            get: { unit.fromKg(set.weightKg) },
            set: { set.weightKg = unit.toKg($0) }
        )
    }

    private var repsBinding: Binding<Double> {
        Binding(
            get: { Double(set.reps) },
            set: { set.reps = Int($0) }
        )
    }
}

struct RestTimerBar: View {
    @Environment(RestTimer.self) private var restTimer

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { timeline in
            let remaining = max(0, (restTimer.endDate ?? timeline.date).timeIntervalSince(timeline.date))
            VStack(spacing: 8) {
                HStack {
                    Label("Rest", systemImage: "hourglass")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(remaining.rounded(.up).clockText)
                        .font(.title3.weight(.bold).monospacedDigit())
                }
                ProgressView(value: remaining, total: Double(max(1, restTimer.totalSeconds)))
                HStack {
                    Button("−15s") { restTimer.adjust(by: -15) }
                    Spacer()
                    Button("+15s") { restTimer.adjust(by: 15) }
                    Spacer()
                    Button("Skip") { restTimer.stop() }
                        .fontWeight(.semibold)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding()
            .background(.bar)
        }
    }
}
