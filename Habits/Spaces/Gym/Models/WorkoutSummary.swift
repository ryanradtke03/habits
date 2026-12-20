import Foundation

extension SessionDetail {
    /// Goal sets not logged yet, across every exercise. Extra sets on one exercise don't make up
    /// for another.
    var setsRemaining: Int {
        groups.flatMap(\.exercises).reduce(0) { $0 + max($1.goalSets - $1.sets.count, 0) }
    }
}
