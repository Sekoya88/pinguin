import XCTest
@testable import Pinguin

final class PenguinStateMachineTests: XCTestCase {
    func testIdleWaveReturnsToIdle() {
        var sm = PenguinStateMachine()
        XCTAssertEqual(sm.state, .idle)
        sm.send(.tapWave)
        XCTAssertEqual(sm.state, .wave)
        sm.send(.animationEnded)
        XCTAssertEqual(sm.state, .idle)
    }

    func testThinkingToTalkingToIdle() {
        var sm = PenguinStateMachine()
        sm.send(.startThinking)
        XCTAssertEqual(sm.state, .think)
        sm.send(.startTalking)
        XCTAssertEqual(sm.state, .talk)
        sm.send(.stopTalking)
        XCTAssertEqual(sm.state, .idle)
    }
}
