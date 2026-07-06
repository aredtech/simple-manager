import XCTest
@testable import SimpleManager

final class SelfExclusionTests: XCTestCase {
    func test_isSelf_falseForForeignBundle() {
        XCTAssertFalse(SelfExclusion.isSelf(bundleIdentifier: "com.example.other"))
    }

    func test_isSelf_falseForNilBundle() {
        XCTAssertFalse(SelfExclusion.isSelf(bundleIdentifier: nil))
    }

    func test_isSelf_trueWhenBundleMatchesCurrent() {
        let bid = SelfExclusion.currentBundleIdentifier
        // Under `swift test`, Bundle.main is the test runner, not our app.
        // We assert the helper behaves consistently with whatever the host bundle is.
        XCTAssertEqual(SelfExclusion.isSelf(bundleIdentifier: bid), bid != nil)
    }
}