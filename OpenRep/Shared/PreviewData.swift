import Foundation

/// A few hand-written exercises for SwiftUI previews and tests (same shape as MoveKit data).
enum PreviewData {
    static let exercises: [Exercise] = [
        Exercise(id: "1", slug: "barbell-squat", name: "Barbell Squat",
                 primaryMuscles: ["Quadriceps"], secondaryMuscles: ["Glutes", "Hamstrings"],
                 equipment: ["Barbell", "Squat Rack"], movementPattern: ["Squat"],
                 difficulty: "intermediate", met: 5, mechanic: "compound", forceType: "push"),
        Exercise(id: "2", slug: "pull-ups", name: "Pull-ups", aliases: ["Pull Up"],
                 primaryMuscles: ["Back"], secondaryMuscles: ["Biceps"],
                 equipment: ["Pull-up Bar"], movementPattern: ["Pull"],
                 difficulty: "intermediate", met: 8, mechanic: "compound", forceType: "pull"),
        Exercise(id: "3", slug: "dumbbell-curl", name: "Dumbbell Curl",
                 primaryMuscles: ["Biceps"], secondaryMuscles: ["Forearms"],
                 equipment: ["Dumbbell"], movementPattern: ["Isolation"],
                 difficulty: "beginner", met: 3.5, mechanic: "isolation", forceType: "pull"),
    ]
}
