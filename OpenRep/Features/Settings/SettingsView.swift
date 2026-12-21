import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(ExerciseCatalog.self) private var catalog
    @Environment(\.modelContext) private var context
    @AppStorage(WeightUnit.storageKey) private var unit: WeightUnit = .localeDefault
    @AppStorage(RestTimer.storageKey) private var restSeconds = RestTimer.defaultSeconds
    #if DEBUG
    @AppStorage("showDevPreviews") private var showDevPreviews = false
    #endif

    @State private var confirmingErase = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Training") {
                    Picker("Weight unit", selection: $unit) {
                        ForEach(WeightUnit.allCases) { Text($0.symbol).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Stepper(value: $restSeconds, in: 0...600, step: 15) {
                        LabeledContent("Rest timer", value: restSeconds == 0 ? "Off" : TimeInterval(restSeconds).clockText)
                    }
                }

                Section {
                    LabeledContent("Exercises", value: "\(catalog.exercises.count)")
                    if let updated = catalog.lastUpdated {
                        LabeledContent("Last downloaded", value: updated.formatted(date: .abbreviated, time: .shortened))
                    }
                    Button {
                        Task { await catalog.refresh() }
                    } label: {
                        if catalog.state == .loading {
                            HStack { ProgressView(); Text("Downloading…") }
                        } else {
                            Text("Check for new exercises")
                        }
                    }
                    .disabled(catalog.state == .loading)
                    if let error = catalog.refreshError {
                        Text("Last download failed: \(error)")
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                } header: {
                    Text("Exercise library")
                } footer: {
                    Text("The list comes from the MoveKit Open Exercise Database and is saved on your phone, so it works offline.")
                }

                Section("Credits and licences") {
                    MoveKitAttribution()
                    if let note = catalog.license.note {
                        Text(note).font(.footnote).foregroundStyle(.secondary)
                    }
                    Link("MoveKit Open Exercise Database", destination: URL(string: "https://movekit-dev.github.io/exercise-database/")!)
                    Link("CC BY 4.0 licence", destination: URL(string: "https://creativecommons.org/licenses/by/4.0/")!)
                    Text("OpenRep's own code is open source under the MIT licence.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                #if DEBUG
                Section {
                    Toggle("Show MoveKit preview images", isOn: $showDevPreviews)
                } header: {
                    Text("Developer")
                } footer: {
                    Text("Watermarked previews are licensed for development and evaluation only. This switch doesn't exist in release builds.")
                }
                #endif

                Section {
                    Button("Erase all workouts and routines", role: .destructive) { confirmingErase = true }
                } footer: {
                    Text("Everything stays on this device. There is no account and no server.")
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Erase all workouts and routines?", isPresented: $confirmingErase, titleVisibility: .visible) {
                Button("Erase everything", role: .destructive, action: eraseAll)
            } message: {
                Text("This can't be undone.")
            }
        }
    }

    private func eraseAll() {
        for workout in (try? context.fetch(FetchDescriptor<Workout>())) ?? [] { context.delete(workout) }
        for routine in (try? context.fetch(FetchDescriptor<Routine>())) ?? [] { context.delete(routine) }
        try? context.save()
    }
}
