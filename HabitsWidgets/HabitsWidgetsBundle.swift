import ActivityKit
import SwiftUI
import WidgetKit

/// I6b spike: a throwaway widget extension that only provides a test Live Activity.
@main
struct HabitsWidgetsBundle: WidgetBundle {
    var body: some Widget {
        SpikeLiveActivity()
    }
}

struct SpikeLiveActivity: Widget {
    private let cyan = Color(red: 0, green: 0.898, blue: 1)
    private let orange = Color(red: 1, green: 0.62, blue: 0.17)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SpikeActivityAttributes.self) { context in
            // Lock Screen and banner.
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(context.attributes.workoutTitle)
                        .font(.headline)
                    Text("\(context.state.setsLogged) sets logged")
                        .font(.subheadline)
                        .foregroundStyle(cyan)
                }
                Spacer()
                Text(timerInterval: context.attributes.startedAt...Date.distantFuture, countsDown: false)
                    .font(.title2.monospacedDigit())
                    .foregroundStyle(orange)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 90)
            }
            .padding()
            .activityBackgroundTint(.black.opacity(0.8))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("\(context.state.setsLogged)", systemImage: "dumbbell.fill")
                        .foregroundStyle(cyan)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.attributes.startedAt...Date.distantFuture, countsDown: false)
                        .monospacedDigit()
                        .foregroundStyle(orange)
                        .frame(width: 70)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.attributes.workoutTitle)
                }
            } compactLeading: {
                Text("\(context.state.setsLogged)")
                    .foregroundStyle(cyan)
            } compactTrailing: {
                Text(timerInterval: context.attributes.startedAt...Date.distantFuture, countsDown: false)
                    .monospacedDigit()
                    .foregroundStyle(orange)
                    .frame(width: 44)
            } minimal: {
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(cyan)
            }
        }
    }
}
