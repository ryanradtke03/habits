import SwiftUI

/// The sheets the Workouts home screen can open.
enum GymSheet: Hashable, Identifiable {
    /// Pick a template to start from, or create one.
    case newWorkout
    /// The template editor.
    case createTemplate
    /// The template editor, opened to start a workout: after saving, the app offers to start it.
    case createTemplateToStart
    /// The template editor, filled in with a saved template.
    case editTemplate(WorkoutTemplate)

    var id: Self { self }
}
