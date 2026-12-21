#if DEBUG
    import Foundation
    import SwiftData

    /// Realistic, repeatable Gym data for development, previews and tests. Debug builds only.
    ///
    /// Produces 4 templates, 30 finished sessions spread over the last 8 weeks with slowly rising
    /// weights, and 1 in-progress session. The same `seed` and `now` always give the same data.
    enum SampleData {
        static let finishedSessionCount = 30
        static let weeksOfHistory = 8
        /// Fixed ID of the in-progress sample session, so UI tests can deep-link to it.
        /// How long ago today's workout started. `-debug.sampleWorkoutMinutesAgo 600` makes it one
        /// left running, for testing the "Finish this workout?" question.
        static var inProgressMinutesAgo: Int {
            let minutes = UserDefaults.standard.integer(forKey: "debug.sampleWorkoutMinutesAgo")
            return minutes > 0 ? minutes : 10
        }

        static let inProgressSessionID = UUID(uuidString: "5A3B1E00-0000-4000-8000-0000000000A1")!

        /// Inserts the sample data and saves once. A larger `sessionCount` reaches further back
        /// at the same pace of workouts, for testing long histories.
        static func insert(
            into context: ModelContext,
            now: Date = .now,
            seed: UInt64 = 42,
            sessionCount: Int = finishedSessionCount
        ) throws {
            var builder = Builder(context: context, rng: SeededGenerator(seed: seed))
            let templates = plans.map { builder.makeTemplate(from: $0) }

            let calendar = Calendar.current
            let historyDays = Double(weeksOfHistory * 7 - 2) * Double(sessionCount) / Double(finishedSessionCount)
            for index in 0..<sessionCount {
                // Oldest first, evenly spread from ~8 weeks ago to 2 days ago, in the evening.
                let daysAgo = historyDays - Double(index) * historyDays / Double(sessionCount)
                let day = calendar.startOfDay(for: now.addingTimeInterval(-daysAgo * 86_400))
                let start = day.addingTimeInterval(17 * 3600 + Double(builder.rng.next(upperBound: 120)) * 60)
                let template = templates[index % templates.count]
                let progress = Double(index) / Double(max(sessionCount - 1, 1))  // 0 = oldest, 1 = newest
                builder.makeSession(from: template, start: start, progress: progress, finish: true)
            }

            // Today's workout: started 10 minutes ago, two sets logged on the first exercise.
            let current = builder.makeSession(
                from: templates[0],
                start: now.addingTimeInterval(-Double(inProgressMinutesAgo) * 60),
                progress: 1,
                finish: false,
                setLimit: 2
            )
            current.uuid = inProgressSessionID

            try context.save()
        }

        // MARK: - Templates

        private struct Goal {
            let movement: String
            var variant: String?
            let sets: Int
            let reps: Int
            /// nil means bodyweight.
            let weight: Double?
        }

        private struct GroupPlan {
            let title: String
            var note = ""
            let goals: [Goal]
        }

        private struct TemplatePlan {
            let title: String
            let groups: [GroupPlan]
        }

        private static let plans: [TemplatePlan] = [
            TemplatePlan(
                title: "CHEST and TRI",
                groups: [
                    GroupPlan(
                        title: "Chest",
                        goals: [
                            Goal(movement: "Bench Press", sets: 4, reps: 8, weight: 185),
                            Goal(movement: "Bench Press", variant: "Incline Dumbbell", sets: 3, reps: 10, weight: 60),
                            Goal(movement: "Cable Fly", sets: 3, reps: 12, weight: 30),
                        ]),
                    GroupPlan(
                        title: "Triceps", note: "Superset",
                        goals: [
                            Goal(movement: "Dips", sets: 3, reps: 10, weight: nil),
                            Goal(movement: "Tricep Pushdown", sets: 3, reps: 12, weight: 50),
                        ]),
                ]),
            TemplatePlan(
                title: "BACK and BI",
                groups: [
                    GroupPlan(
                        title: "Back",
                        goals: [
                            Goal(movement: "Pull-up", sets: 4, reps: 8, weight: nil),
                            Goal(movement: "Barbell Row", sets: 4, reps: 8, weight: 155),
                            Goal(movement: "Lat Pulldown", sets: 3, reps: 10, weight: 120),
                        ]),
                    GroupPlan(
                        title: "Biceps",
                        goals: [
                            Goal(movement: "Curl", variant: "Dumbbell", sets: 3, reps: 10, weight: 30),
                            Goal(movement: "Curl", variant: "Hammer", sets: 3, reps: 12, weight: 25),
                        ]),
                ]),
            TemplatePlan(
                title: "LEGS",
                groups: [
                    GroupPlan(
                        title: "Main",
                        goals: [
                            Goal(movement: "Squat", sets: 5, reps: 5, weight: 225),
                            Goal(movement: "Romanian Deadlift", sets: 3, reps: 8, weight: 185),
                        ]),
                    GroupPlan(
                        title: "Accessories",
                        goals: [
                            Goal(movement: "Leg Press", sets: 3, reps: 12, weight: 270),
                            Goal(movement: "Calf Raise", sets: 4, reps: 15, weight: 90),
                        ]),
                ]),
            TemplatePlan(
                title: "SHOULDERS",
                groups: [
                    GroupPlan(
                        title: "Press",
                        goals: [
                            Goal(movement: "Overhead Press", sets: 4, reps: 6, weight: 115),
                            Goal(movement: "Lateral Raise", sets: 3, reps: 15, weight: 20),
                        ]),
                    GroupPlan(
                        title: "Rear delts",
                        goals: [
                            Goal(movement: "Face Pull", sets: 3, reps: 15, weight: 40),
                            Goal(movement: "Reverse Fly", sets: 3, reps: 12, weight: 15),
                        ]),
                ]),
        ]

        /// Holds the context, random generator and exercise library while data is built.
        private struct Builder {
            let context: ModelContext
            var rng: SeededGenerator
            /// One `ExerciseDef` per movement and variant, as the real library would have.
            var defsByKey: [String: ExerciseDef] = [:]

            init(context: ModelContext, rng: SeededGenerator) {
                self.context = context
                self.rng = rng
            }

            mutating func def(_ movement: String, _ variant: String?) -> ExerciseDef {
                let key = "\(movement)|\(variant ?? "")"
                if let existing = defsByKey[key] { return existing }
                let def = ExerciseDef(movement: movement, variant: variant)
                context.insert(def)
                defsByKey[key] = def
                return def
            }

            mutating func makeTemplate(from plan: TemplatePlan) -> WorkoutTemplate {
                let template = WorkoutTemplate(title: plan.title)
                context.insert(template)
                for (groupIndex, groupPlan) in plan.groups.enumerated() {
                    let group = TemplateGroup(title: groupPlan.title, note: groupPlan.note, order: groupIndex)
                    template.groups.append(group)
                    for (exerciseIndex, goal) in groupPlan.goals.enumerated() {
                        group.exercises.append(
                            TemplateExercise(
                                exerciseDef: def(goal.movement, goal.variant),
                                goalSets: goal.sets,
                                goalReps: goal.reps,
                                goalWeight: goal.weight,
                                isBodyweight: goal.weight == nil,
                                order: exerciseIndex
                            )
                        )
                    }
                }
                return template
            }

            /// Copies the template and logs goal sets in order, up to `setLimit` sets (all if nil).
            /// `progress` scales weights from about 85% (oldest) to 100% (newest) of the goal.
            @discardableResult
            mutating func makeSession(
                from template: WorkoutTemplate,
                start: Date,
                progress: Double,
                finish: Bool,
                setLimit: Int? = nil
            ) -> Session {
                let session = Session(
                    uuid: rng.nextUUID(),
                    title: template.title,
                    createdAt: start,
                    template: template
                )
                context.insert(session)
                var clock = start.addingTimeInterval(4 * 60)
                var setsLeft = setLimit ?? .max

                for templateGroup in template.orderedGroups {
                    let group = SessionGroup(
                        title: templateGroup.title, note: templateGroup.note, order: templateGroup.order)
                    session.groups.append(group)
                    for goal in templateGroup.orderedExercises {
                        let exercise = SessionExercise(
                            exerciseDef: goal.exerciseDef,
                            goalSets: goal.goalSets,
                            goalReps: goal.goalReps,
                            goalWeight: goal.goalWeight,
                            isBodyweight: goal.isBodyweight,
                            order: goal.order
                        )
                        group.exercises.append(exercise)
                        let weight = goal.goalWeight.map { SampleData.roundToPlate($0 * (0.85 + 0.15 * progress)) }
                        for setIndex in 0..<goal.goalSets where setsLeft > 0 {
                            setsLeft -= 1
                            // Later sets sometimes fall a rep or two short.
                            let missed = setIndex >= 2 ? Int(rng.next(upperBound: 3)) : 0
                            let reps = max(1, goal.goalReps - missed)
                            let note = missed == 2 && setIndex == goal.goalSets - 1 ? "Tough last set" : ""
                            exercise.sets.append(
                                SetEntry(
                                    reps: reps,
                                    weight: weight,
                                    isBodyweight: goal.isBodyweight,
                                    loggedAt: clock,
                                    note: note
                                )
                            )
                            clock.addTimeInterval(Double(120 + rng.next(upperBound: 60)))
                        }
                    }
                }

                if finish {
                    session.status = .finished
                    session.finishedAt = clock.addingTimeInterval(3 * 60)
                }
                if template.lastUsedAt.map({ $0 < start }) ?? true {
                    template.lastUsedAt = start
                }
                return session
            }
        }

        /// Rounds to the nearest 2.5 lb so weights look like real plate loads.
        private static func roundToPlate(_ weight: Double) -> Double {
            (weight / 2.5).rounded() * 2.5
        }
    }

    /// A small deterministic random generator (SplitMix64), so sample data never changes between runs.
    struct SeededGenerator: RandomNumberGenerator {
        private var state: UInt64

        init(seed: UInt64) {
            state = seed
        }

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var value = state
            value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
            value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
            return value ^ (value >> 31)
        }

        mutating func next(upperBound: UInt64) -> UInt64 {
            next() % upperBound
        }

        /// A version 4 UUID built from the generator, so IDs repeat between runs too.
        mutating func nextUUID() -> UUID {
            var bytes = [UInt8](repeating: 0, count: 16)
            for index in 0..<2 {
                withUnsafeBytes(of: next()) { bytes.replaceSubrange((index * 8)..<(index * 8 + 8), with: $0) }
            }
            bytes[6] = (bytes[6] & 0x0F) | 0x40
            bytes[8] = (bytes[8] & 0x3F) | 0x80
            return UUID(
                uuid: (
                    bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                    bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
                )
            )
        }
    }
#endif
