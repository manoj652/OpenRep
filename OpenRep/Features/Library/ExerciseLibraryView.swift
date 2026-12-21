import SwiftUI

struct ExerciseLibraryView: View {
    @Environment(ExerciseCatalog.self) private var catalog
    @Environment(FavoritesStore.self) private var favorites

    @State private var searchText = ""
    @State private var filter = ExerciseFilter()
    @State private var showingFilters = false

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Exercises")
                .navigationDestination(for: Exercise.self) { ExerciseDetailView(exercise: $0) }
                .searchable(text: $searchText, prompt: "Name, muscle or equipment")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showingFilters = true } label: {
                            Label(
                                "Filters",
                                systemImage: filter.isActive
                                    ? "line.3.horizontal.decrease.circle.fill"
                                    : "line.3.horizontal.decrease.circle"
                            )
                        }
                    }
                }
                .sheet(isPresented: $showingFilters) {
                    FilterSheet(filter: $filter)
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if catalog.exercises.isEmpty {
            if case .failed(let message) = catalog.state {
                ContentUnavailableView {
                    Label("Couldn't load exercises", systemImage: "wifi.exclamationmark")
                } description: {
                    Text("The exercise list downloads once, then works offline.\n\(message)")
                } actions: {
                    Button("Try again") { Task { await catalog.refresh() } }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                ProgressView("Loading exercises…")
            }
        } else {
            ExerciseResultsList(searchText: searchText, filter: $filter)
                .refreshable { await catalog.refresh() }
        }
    }
}

private struct ExerciseResultsList: View {
    @Environment(ExerciseCatalog.self) private var catalog
    @Environment(FavoritesStore.self) private var favorites

    let searchText: String
    @Binding var filter: ExerciseFilter

    var body: some View {
        let results = catalog.exercises.filter {
            filter.matches($0, favorites: favorites.ids) && $0.matches(search: searchText)
        }
        List {
            if filter.isActive {
                Section {
                    HStack {
                        Label("\(filter.activeCount) filter\(filter.activeCount == 1 ? "" : "s") on", systemImage: "line.3.horizontal.decrease")
                        Spacer()
                        Button("Clear") { filter = ExerciseFilter() }
                    }
                    .font(.subheadline)
                }
            }
            Section {
                ForEach(results) { exercise in
                    NavigationLink(value: exercise) {
                        ExerciseRow(exercise: exercise, isFavorite: favorites.contains(exercise.id))
                    }
                }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(results.count) of \(catalog.exercises.count) exercises")
                    MoveKitAttribution()
                }
            }
        }
        .overlay {
            if results.isEmpty {
                if searchText.isEmpty {
                    ContentUnavailableView("No matches", systemImage: "line.3.horizontal.decrease.circle",
                                           description: Text("Try removing a filter."))
                } else {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
    }
}

struct ExerciseRow: View {
    let exercise: Exercise
    var isFavorite = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(exercise.name).font(.body)
                    if isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(.yellow)
                            .accessibilityLabel("Favourite")
                    }
                }
                if !exercise.summary.isEmpty {
                    Text(exercise.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            if let level = exercise.difficulty {
                DifficultyBadge(level: level)
            }
        }
    }
}
