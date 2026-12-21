import SwiftData
import SwiftUI

@main
struct OpenRepApp: App {
    @State private var catalog = ExerciseCatalog()
    @State private var favorites = FavoritesStore()
    @State private var router = AppRouter()
    @State private var restTimer = RestTimer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(catalog)
                .environment(favorites)
                .environment(router)
                .environment(restTimer)
                .task { await catalog.loadIfNeeded() }
        }
        .modelContainer(for: AppSchema.models, inMemory: DemoData.isRequested) { result in
            if DemoData.isRequested, case .success(let container) = result {
                DemoData.insert(into: container.mainContext)
            }
        }
    }
}

struct ContentView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.selectedTab) {
            ExerciseLibraryView()
                .tabItem { Label("Exercises", systemImage: "dumbbell") }
                .tag(AppTab.exercises)
            WorkoutHomeView()
                .tabItem { Label("Workout", systemImage: "figure.strengthtraining.traditional") }
                .tag(AppTab.workout)
            HistoryView()
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
                .tag(AppTab.history)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
    }
}

#Preview {
    ContentView()
        .environment(ExerciseCatalog(exercises: PreviewData.exercises))
        .environment(FavoritesStore())
        .environment(AppRouter())
        .environment(RestTimer())
        .modelContainer(for: AppSchema.models, inMemory: true)
}
