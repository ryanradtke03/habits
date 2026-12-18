import SwiftData
import SwiftUI

/// Placeholder root. Replaced by AppHome in I5b.
struct RootView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.largeTitle)
            Text("Habits")
                .font(.largeTitle.bold())
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    RootView()
        .modelContainer(try! AppModelContainer.inMemory())  // swiftlint:disable:this force_try
}
