#if DEBUG
    import SwiftData
    import SwiftUI

    /// Gives a SwiftUI preview the shared sample-data store and a `GymStore`.
    ///
    /// Use it on every preview that shows data: `#Preview(traits: .sampleData) { ... }`.
    /// Xcode builds the store once and shares it across previews.
    struct SampleDataPreview: PreviewModifier {
        static func makeSharedContext() async throws -> ModelContainer {
            try makeContainer()
        }

        /// An in-memory store filled with `SampleData`. Also used by tests.
        static func makeContainer(now: Date = .now) throws -> ModelContainer {
            let container = try AppModelContainer.inMemory()
            try SampleData.insert(into: container.mainContext, now: now)
            return container
        }

        func body(content: Content, context: ModelContainer) -> some View {
            content
                .modelContainer(context)
                .environment(GymStore(context: context.mainContext))
        }
    }

    extension PreviewTrait where T == Preview.ViewTraits {
        /// The shared sample data store plus a `GymStore`. See `SampleDataPreview`.
        static var sampleData: Self { .modifier(SampleDataPreview()) }
    }
#endif
