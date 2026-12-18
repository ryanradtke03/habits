#if DEBUG
    import Foundation

    /// Developer switches. This file, and everything that reads it, is compiled out of Release builds.
    ///
    /// Each flag can also be set for one run with a launch argument, e.g. `-debug.seedSampleData YES`.
    enum DebugFlags {
        private static let seedSampleDataKey = "debug.seedSampleData"

        /// Fill an empty store with `SampleData` at launch. Off by default, because every build
        /// on a phone signed with the free Personal Team is a Debug build and holds real data.
        static var seedSampleData: Bool {
            get { UserDefaults.standard.bool(forKey: seedSampleDataKey) }
            set { UserDefaults.standard.set(newValue, forKey: seedSampleDataKey) }
        }
    }
#endif
