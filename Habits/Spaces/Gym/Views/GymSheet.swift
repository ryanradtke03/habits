import SwiftUI

/// The sheets the Workouts home screen can open.
enum GymSheet: String, Identifiable {
    /// Pick a template to start from, or create one.
    case newWorkout
    /// The template editor.
    case createTemplate

    var id: Self { self }
}
