import SwiftData
import SwiftUI

/// Placeholder root. Replaced by AppHome in I5b.
struct RootView: View {
    #if DEBUG
        @State private var showingDebugMenu = false
    #endif

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.largeTitle)
                Text("Habits")
                    .font(.largeTitle.bold())
            }
            #if DEBUG
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Debug menu", systemImage: "ladybug") {
                            showingDebugMenu = true
                        }
                    }
                }
                .sheet(isPresented: $showingDebugMenu) {
                    DebugMenuView()
                }
            #endif
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    RootView()
        .modelContainer(try! AppModelContainer.inMemory())  // swiftlint:disable:this force_try
}
