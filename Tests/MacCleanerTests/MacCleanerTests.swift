import Foundation
import MacCleanerCore
import XCTest

final class PrivilegedPathAllowlistTests: XCTestCase {
    func testAllowsSystemCachesPrefix() {
        XCTAssertTrue(PrivilegedPathAllowlist.isAllowed(path: "/Library/Caches/com.apple.foo"))
    }

    func testRejectsArbitraryPath() {
        XCTAssertFalse(PrivilegedPathAllowlist.isAllowed(path: "/Users/me/Secret"))
        XCTAssertFalse(PrivilegedPathAllowlist.isAllowed(path: "/"))
    }

    func testAllowsVarLog() {
        XCTAssertTrue(PrivilegedPathAllowlist.isAllowed(path: "/private/var/log/system.log"))
    }
}

final class CloudScanExclusionsTests: XCTestCase {
    func testOneDrivePathExcluded() throws {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let ex = CloudScanExclusions(skipCloudRoots: true)
        let url = URL(fileURLWithPath: "\(home)/OneDrive/Documents/file.txt")
        XCTAssertTrue(ex.isUnderExcludedCloudRoot(url: url))
    }

    func testOneDriveWorkExcluded() throws {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let ex = CloudScanExclusions(skipCloudRoots: true)
        let url = URL(fileURLWithPath: "\(home)/OneDrive - Contoso/a.txt")
        XCTAssertTrue(ex.isUnderExcludedCloudRoot(url: url))
    }

    func testNotExcludedWhenDisabled() throws {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let ex = CloudScanExclusions(skipCloudRoots: false)
        let url = URL(fileURLWithPath: "\(home)/OneDrive/x")
        XCTAssertFalse(ex.isUnderExcludedCloudRoot(url: url))
    }

    func testMobileDocumentsExcluded() throws {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let ex = CloudScanExclusions(skipCloudRoots: true)
        let url = URL(fileURLWithPath: "\(home)/Library/Mobile Documents/com~apple~CloudDocs/Docs/a.pages")
        XCTAssertTrue(ex.isUnderExcludedCloudRoot(url: url))
    }
}

final class DockerSizeParseTests: XCTestCase {
    func testParseHumanSize() {
        XCTAssertEqual(DockerScanService.parseHumanSize("0B"), 0)
        XCTAssertEqual(DockerScanService.parseHumanSize("512MB"), 512 * 1_048_576)
        XCTAssertGreaterThan(DockerScanService.parseHumanSize("1.5GB"), 1_500_000_000)
    }
}

final class BuiltinRulesRiskTests: XCTestCase {
    func testUserCachesRisk() {
        let r = BuiltinRules.rule(for: .userCaches)
        XCTAssertNotNil(r)
        XCTAssertEqual(r?.risk, 2)
        XCTAssertEqual(r?.requiresAdmin, false)
    }

    func testSystemCachesRequiresAdmin() {
        let r = BuiltinRules.rule(for: .systemCaches)
        XCTAssertNotNil(r)
        XCTAssertTrue(r?.requiresAdmin == true)
        XCTAssertEqual(r?.risk, 4)
    }
}
