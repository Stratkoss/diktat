import Testing
@testable import DiktatCore

@Test func holdStartsAfterDelayAndFinishesOnRelease() {
    var g = HotkeyGate()
    #expect(g.handle(.controlDown(at: 0)) == nil)
    #expect(g.handle(.tick(at: 0.29)) == nil)
    #expect(g.handle(.tick(at: 0.31)) == .start)
    #expect(g.handle(.tick(at: 0.5)) == nil)
    #expect(g.handle(.controlUp(at: 2)) == .finish)
}

@Test func quickTapDoesNothing() {
    var g = HotkeyGate()
    #expect(g.handle(.controlDown(at: 0)) == nil)
    #expect(g.handle(.controlUp(at: 0.1)) == nil)
    #expect(g.handle(.tick(at: 1)) == nil)
}

@Test func comboBeforeStartIsSilent() {
    var g = HotkeyGate()
    #expect(g.handle(.controlDown(at: 0)) == nil)
    #expect(g.handle(.otherKeyDown) == nil)
    #expect(g.handle(.tick(at: 1)) == nil)
    #expect(g.handle(.controlUp(at: 1.2)) == nil)
}

@Test func comboWhileRecordingCancels() {
    var g = HotkeyGate()
    #expect(g.handle(.controlDown(at: 0)) == nil)
    #expect(g.handle(.tick(at: 0.4)) == .start)
    #expect(g.handle(.otherKeyDown) == .cancel)
    #expect(g.handle(.controlUp(at: 1)) == nil)
}

@Test func ctrlShiftNeverStarts() {
    var g = HotkeyGate()
    #expect(g.handle(.controlDown(at: 0)) == nil)
    #expect(g.handle(.otherModifierDown) == nil)
    #expect(g.handle(.tick(at: 1)) == nil)
    #expect(g.handle(.controlUp(at: 1.1)) == nil)
}

@Test func secondControlIgnored() {
    var g = HotkeyGate()
    #expect(g.handle(.controlDown(at: 0)) == nil)
    #expect(g.handle(.controlDown(at: 0.1)) == nil)
    #expect(g.handle(.tick(at: 0.31)) == .start)
}

@Test func reusableAfterRelease() {
    var g = HotkeyGate()
    _ = g.handle(.controlDown(at: 0))
    _ = g.handle(.tick(at: 0.4))
    _ = g.handle(.controlUp(at: 1))
    #expect(g.handle(.controlDown(at: 2)) == nil)
    #expect(g.handle(.tick(at: 2.4)) == .start)
    #expect(g.handle(.controlUp(at: 3)) == .finish)
}

@Test func idleIgnoresEverythingButControlDown() {
    var g = HotkeyGate()
    #expect(g.handle(.otherKeyDown) == nil)
    #expect(g.handle(.otherModifierDown) == nil)
    #expect(g.handle(.tick(at: 5)) == nil)
    #expect(g.handle(.controlUp(at: 6)) == nil)
    #expect(g.handle(.controlDown(at: 7)) == nil)
    #expect(g.handle(.tick(at: 7.4)) == .start)
}
