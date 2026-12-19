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

        /// How many finished workouts sample data has. Set with `-debug.sampleSessionCount 250` to
        /// test a long history.
        static var sampleSessionCount: Int {
            let count = UserDefaults.standard.integer(forKey: "debug.sampleSessionCount")
            return count > 0 ? count : SampleData.finishedSessionCount
        }

        /// Run on an empty, temporary store and leave the real one alone. For UI tests, set with
        /// `-debug.inMemoryStore YES`; add `-debug.seedSampleData YES` to start with sample data.
        static var inMemoryStore: Bool {
            UserDefaults.standard.bool(forKey: "debug.inMemoryStore")
        }

        /// Turn UIKit's animations off. For UI tests, set with `-debug.disableAnimations YES`: they
        /// wait for animations to end, and sometimes miss the end of the keyboard's.
        static var disableAnimations: Bool {
            UserDefaults.standard.bool(forKey: "debug.disableAnimations")
        }
    }
#endif
