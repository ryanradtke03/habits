import ActivityKit
import SwiftUI
import WidgetKit

/// The workout in progress on the Lock Screen and in the Dynamic Island.
///
/// The Lock Screen card (L4) and expanded island (L3) are placeholders for now.
struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            HStack {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(context.attributes.title)
                        .font(Font.ds.headline)
                        .foregroundStyle(Color.ds.text)
                    Text("\(context.state.setsDone) of \(context.state.setsPlanned) sets")
                        .font(Font.ds.subheadline)
                        .foregroundStyle(Color.ds.primary)
                }
                Spacer()
                WorkoutTimer(startedAt: context.attributes.startedAt)
                    .font(Font.ds.title.monospacedDigit())
            }
            .padding(Spacing.lg)
            .activityBackgroundTint(Color.ds.bg)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.attributes.title)
                        .font(Font.ds.headline)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    WorkoutTimer(startedAt: context.attributes.startedAt)
                        .font(Font.ds.headline.monospacedDigit())
                }
            } compactLeading: {
                Text("\(context.state.setsDone)")
                    .foregroundStyle(Color.ds.primary)
            } compactTrailing: {
                WorkoutTimer(startedAt: context.attributes.startedAt)
            } minimal: {
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(Color.ds.primary)
            }
        }
    }
}

/// Time since the workout started, counting up, in the accent color.
struct WorkoutTimer: View {
    let startedAt: Date

    var body: some View {
        Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
            .monospacedDigit()
            .multilineTextAlignment(.trailing)
            .foregroundStyle(Color.ds.accent)
    }
}
