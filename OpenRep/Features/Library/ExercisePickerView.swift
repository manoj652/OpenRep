import SwiftUI

/// Pick one or more exercises (used by the workout and routine screens).
struct ExercisePickerView: View {
    @Environment(ExerciseCatalog.self) private var catalog
    @Environment(FavoritesStore.self) private var favorites
    @Environment(\.dismiss) private var dismiss

    let onPick: ([Exercise]) -> Void

    @State private var searchText = ""
    @State private var filter = ExerciseFilter()
    @State private var selected: [Exercise] = []
    @State private var showingFilters = false

    var body: some View {
        NavigationStack {
            let results = catalog.exercises.filter {
                filter.matches($0, favorites: favorites.ids) && $0.matches(search: searchText)
            }
            List(results) { exercise in
                Button {
                    toggle(exercise)
                } label: {
                    HStack {
                        ExerciseRow(exercise: exercise, isFavorite: favorites.contains(exercise.id))
                            .foregroundStyle(Color.primary)
                        Image(systemName: isSelected(exercise) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isSelected(exercise) ? Color.accentColor : .secondary)
                            .imageScale(.large)
                    }
                }
            }
            .overlay {
                if catalog.exercises.isEmpty {
                    ProgressView("Loading exercises…")
                } else if results.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always))
            .navigationTitle("Add exercises")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingFilters = true } label: {
                        Image(systemName: filter.isActive
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                    }
                    .accessibilityLabel("Filters")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(selected.isEmpty ? "Add" : "Add \(selected.count)") {
                        onPick(selected)
                        dismiss()
                    }
                    .disabled(selected.isEmpty)
                }
            }
            .sheet(isPresented: $showingFilters) { FilterSheet(filter: $filter) }
        }
    }

    private func isSelected(_ exercise: Exercise) -> Bool {
        selected.contains(exercise)
    }

    private func toggle(_ exercise: Exercise) {
        if let index = selected.firstIndex(of: exercise) {
            selected.remove(at: index)
        } else {
            selected.append(exercise)
        }
    }
}
