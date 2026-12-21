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

        /// Run on an on-disk store of this name in the temporary folder instead of the real one, so
        /// a UI test can quit the app and open it again on the same data. Set with
        /// `-debug.testStore <name>`; it wins over `inMemoryStore`.
        static var testStoreURL: URL? {
            guard let name = UserDefaults.standard.string(forKey: "debug.testStore"), !name.isEmpty else { return nil }
            return URL.temporaryDirectory.appending(path: "\(name).store")
        }

        /// Put every setting, and the Library's Templates | Exercises switch, back to its default at
        /// launch, so UI tests start the same way each time. Set with `-debug.resetSettings YES`.
        static var resetSettings: Bool {
            UserDefaults.standard.bool(forKey: "debug.resetSettings")
        }

        /// Make Settings' Import read the newest backup in Documents instead of opening the Files
        /// picker, which UI tests can't drive. Set with `-debug.importFromDocuments YES`.
        static var importFromDocuments: Bool {
            UserDefaults.standard.bool(forKey: "debug.importFromDocuments")
        }

        /// Turn UIKit's animations off. For UI tests, set with `-debug.disableAnimations YES`: they
        /// wait for animations to end, and sometimes miss the end of the keyboard's.
        static var disableAnimations: Bool {
            UserDefaults.standard.bool(forKey: "debug.disableAnimations")
        }
    }
#endif
