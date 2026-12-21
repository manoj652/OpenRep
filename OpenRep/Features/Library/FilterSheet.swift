import SwiftUI

struct FilterSheet: View {
    @Environment(ExerciseCatalog.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @Binding var filter: ExerciseFilter

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Favourites only", isOn: $filter.favoritesOnly)
                    Toggle("One side at a time only", isOn: $filter.unilateralOnly)
                    Picker("Mechanic", selection: $filter.mechanic) {
                        ForEach(ExerciseFilter.Mechanic.allCases) { Text($0.title).tag($0) }
                    }
                }

                multiSelect("Muscle", values: catalog.muscles, selection: $filter.muscles) {
                    Toggle("Include secondary muscles", isOn: $filter.includeSecondaryMuscles)
                }
                multiSelect("Equipment", values: catalog.equipment, selection: $filter.equipment)
                multiSelect("Movement", values: catalog.patterns, selection: $filter.patterns)
                multiSelect("Difficulty", values: catalog.difficulties, selection: $filter.difficulties, capitalize: true)
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") { filter = ExerciseFilter() }
                        .disabled(!filter.isActive)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func multiSelect(
        _ title: String,
        values: [String],
        selection: Binding<Set<String>>,
        capitalize: Bool = false
    ) -> some View {
        multiSelect(title, values: values, selection: selection, capitalize: capitalize) { EmptyView() }
    }

    private func multiSelect<Extra: View>(
        _ title: String,
        values: [String],
        selection: Binding<Set<String>>,
        capitalize: Bool = false,
        @ViewBuilder extra: @escaping () -> Extra
    ) -> some View {
        Section {
            DisclosureGroup {
                extra()
                ForEach(values, id: \.self) { value in
                    Button {
                        if selection.wrappedValue.contains(value) {
                            selection.wrappedValue.remove(value)
                        } else {
                            selection.wrappedValue.insert(value)
                        }
                    } label: {
                        HStack {
                            Text(capitalize ? value.capitalized : value).foregroundStyle(Color.primary)
                            Spacer()
                            if selection.wrappedValue.contains(value) {
                                Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text(title)
                    Spacer()
                    if !selection.wrappedValue.isEmpty {
                        Text("\(selection.wrappedValue.count)")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.18), in: Capsule())
                    }
                }
            }
        }
    }
}
