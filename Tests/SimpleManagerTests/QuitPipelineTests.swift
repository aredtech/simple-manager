import XCTest
@testable import SimpleManager

final class QuitPipelineTests: XCTestCase {
    func test_terminatesGracefullyWhenAppQuits() async {
        var terminated = false
        var forceCalls = 0
        let didForce = await QuitPipeline.run(
            terminate: { terminated = true },
            forceTerminate: { forceCalls += 1 },
            isTerminated: { terminated },
            graceSeconds: 2,
            sleep: { _ in /* no wait */ }
        )
        XCTAssertFalse(didForce)
        XCTAssertEqual(forceCalls, 0)
    }

    func test_forcesWhenAppRefusesToQuit() async {
        var terminated = false
        var forceCalls = 0
        let didForce = await QuitPipeline.run(
            terminate: { /* no-op: refuses */ },
            forceTerminate: { terminated = true; forceCalls += 1 },
            isTerminated: { terminated },
            graceSeconds: 2,
            sleep: { _ in /* no wait */ }
        )
        XCTAssertTrue(didForce)
        XCTAssertEqual(forceCalls, 1)
    }

    func test_forceTerminateAlwaysMarksTerminated() async {
        var terminated = false
        let didForce = await QuitPipeline.run(
            terminate: { /* refuses */ },
            forceTerminate: { terminated = true },
            isTerminated: { terminated },
            graceSeconds: 1,
            sleep: { _ in /* no wait */ }
        )
        XCTAssertTrue(didForce)
        XCTAssertTrue(terminated)
    }
}