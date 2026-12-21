import Foundation

/// An exercise as a "Pick N" choice slot sees it. Exercises in one group that share a `choiceID`
/// form a slot, e.g. pick 1 of Shoulder Pulls, Rear Delt Flys and Face Pulls.
protocol ChoiceMember {
    var choiceID: UUID? { get }
    /// How many of the slot's exercises to do. The same on every one in the slot.
    var choicePick: Int { get }
    var goalSets: Int { get }
    var setsDone: Int { get }
}

/// Which exercises of a group count toward the plan, given its choice slots.
///
/// Every ordinary exercise counts. In a slot, every option with a set logged counts, and if fewer
/// than N are started, the first unstarted options make up the rest. So "pick 1 of 3" at 3 sets
/// each plans 3 sets, not 9, and doing a second option anyway still counts its sets.
enum ChoicePlan {
    /// The places, in `exercises`, of the ones that count.
    static func countedIndices(_ exercises: [some ChoiceMember]) -> Set<Int> {
        var counted: Set<Int> = []
        var slots: [UUID: [Int]] = [:]
        for (index, exercise) in exercises.enumerated() {
            if let id = exercise.choiceID {
                slots[id, default: []].append(index)
            } else {
                counted.insert(index)
            }
        }
        for members in slots.values {
            let pick = max(1, exercises[members[0]].choicePick)
            let started = members.filter { exercises[$0].setsDone > 0 }
            counted.formUnion(started)
            counted.formUnion(members.filter { exercises[$0].setsDone == 0 }.prefix(max(0, pick - started.count)))
        }
        return counted
    }

    /// The exercises that count, in order.
    static func counted<Exercise: ChoiceMember>(_ exercises: [Exercise]) -> [Exercise] {
        let counted = countedIndices(exercises)
        return exercises.indices.filter(counted.contains).map { exercises[$0] }
    }

    /// Goal sets across the exercises that count.
    static func setsPlanned(_ exercises: [some ChoiceMember]) -> Int {
        counted(exercises).reduce(0) { $0 + $1.goalSets }
    }

    /// Goal sets not logged yet across the exercises that count. Extra sets on one don't make up
    /// for another.
    static func setsRemaining(_ exercises: [some ChoiceMember]) -> Int {
        counted(exercises).reduce(0) { $0 + max($1.goalSets - $1.setsDone, 0) }
    }

    /// True for an option the plan no longer needs: its slot already has N options started and
    /// this one has no sets. It can still be logged.
    static func isSpare(at index: Int, in exercises: [some ChoiceMember]) -> Bool {
        let exercise = exercises[index]
        guard let id = exercise.choiceID, exercise.setsDone == 0 else { return false }
        let started = exercises.filter { $0.choiceID == id && $0.setsDone > 0 }.count
        return started >= max(1, exercise.choicePick)
    }

    /// Where an exercise sits in its slot, for drawing the slot. Nil outside a slot.
    static func slot(at index: Int, choiceIDs: [UUID?]) -> Slot? {
        guard let id = choiceIDs[index] else { return nil }
        return Slot(
            count: choiceIDs.filter { $0 == id }.count,
            isFirst: index == 0 || choiceIDs[index - 1] != id,
            isLast: index == choiceIDs.count - 1 || choiceIDs[index + 1] != id
        )
    }

    struct Slot: Equatable {
        /// How many options the slot has.
        let count: Int
        let isFirst: Bool
        let isLast: Bool
    }
}

extension SessionExercise: ChoiceMember {
    var setsDone: Int { sets.count }
}

extension SessionDetail.Exercise: ChoiceMember {
    var setsDone: Int { sets.count }
}
