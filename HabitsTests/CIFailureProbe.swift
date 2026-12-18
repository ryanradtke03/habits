import Testing

/// Temporary: proves a failing test fails the CI check. Reverted in the next commit.
@Test func ciFailureProbe() {
    #expect(Bool(false), "Deliberate failure to check CI")
}
