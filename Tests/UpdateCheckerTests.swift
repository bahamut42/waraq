//  Waraq - A native macOS animated wallpaper app.
//  Copyright (C) 2026 Omar A. Othman
//
//  This program is free software: you can redistribute it
//  and/or modify it under the terms of the GNU General
//  Public License as published by the Free Software
//  Foundation, either version 3 of the License, or (at
//  your option) any later version.
//
//  This program is distributed in the hope that it will
//  be useful, but WITHOUT ANY WARRANTY; without even the
//  implied warranty of MERCHANTABILITY or FITNESS FOR A
//  PARTICULAR PURPOSE. See the GNU General Public License
//  for more details.
//
//  You should have received a copy of the GNU General
//  Public License along with this program. If not, see
//  <https://www.gnu.org/licenses/>.
//

import XCTest
@testable import Waraq

final class UpdateCheckerTests: XCTestCase {
    private let releasePage = "https://github.com/bahamut42/waraq/releases/tag/v1.10.0"

    // MARK: Version comparison

    func testVersionsCompareNumerically() throws {
        XCTAssertLessThan(try version("1.9.0"), try version("1.10.0"))
        XCTAssertLessThan(try version("1.0.9"), try version("1.1"))
        XCTAssertGreaterThan(try version("2.0"), try version("1.99.99"))
    }

    func testMissingComponentsCountAsZero() throws {
        XCTAssertEqual(try version("1.0"), try version("1.0.0"))
        XCTAssertLessThan(try version("1"), try version("1.0.1"))
    }

    func testVersionIgnoresTagPrefixAndSuffix() throws {
        XCTAssertEqual(try version("v1.2.3"), try version("1.2.3"))
        XCTAssertEqual(try version("v1.0.0-rc2"), try version("1.0.0"))
        XCTAssertEqual(try version("v1.2.3").description, "1.2.3")
    }

    func testInvalidVersionsAreRejected() {
        for text in ["", "v", "nightly", "1..2", "1.x", "-1.0"] {
            XCTAssertNil(AppVersion(text), text)
        }
    }

    // MARK: Response parsing

    func testNewerReleaseIsAvailable() async throws {
        let status = await check(current: "1.9.0", body: release(tag: "v1.10.0"))
        XCTAssertEqual(
            status,
            try .available(version: "1.10.0", page: XCTUnwrap(URL(string: releasePage)))
        )
    }

    func testSameOrOlderReleaseIsUpToDate() async {
        let same = await check(current: "1.10.0", body: release(tag: "v1.10.0"))
        XCTAssertEqual(same, .upToDate)
        let older = await check(current: "1.11.0", body: release(tag: "v1.10.0"))
        XCTAssertEqual(older, .upToDate)
    }

    func testBadResponsesFail() async {
        let bodies = [
            "<html></html>",
            "{}",
            release(tag: "nightly"),
            release(tag: "v9.0.0", page: "https://example.com/bahamut42/waraq/releases/tag/v9.0.0"),
            release(tag: "v9.0.0", page: "file:///bahamut42/waraq/releases/tag/v9.0.0"),
        ]
        for body in bodies {
            let status = await check(current: "1.0.0", body: body)
            XCTAssertEqual(status, .failed(.badResponse), body)
        }
        let serverError = await check(current: "1.0.0", code: 500, body: "")
        XCTAssertEqual(serverError, .failed(.badResponse))
    }

    func testRateLimitFails() async {
        for code in [403, 429] {
            let status = await check(current: "1.0.0", code: code, body: "{}")
            XCTAssertEqual(status, .failed(.rateLimited))
        }
    }

    func testOfflineFails() async {
        let checker = UpdateChecker(currentVersion: "1.0.0") { _ in
            throw URLError(.notConnectedToInternet)
        }
        let status = await checker.check()
        XCTAssertEqual(status, .failed(.unreachable))
    }

    // MARK: Helpers

    private func version(_ text: String) throws -> AppVersion {
        try XCTUnwrap(AppVersion(text))
    }

    private func release(tag: String, page: String? = nil) -> String {
        #"{"tag_name": "\#(tag)", "html_url": "\#(page ?? releasePage)", "draft": false}"#
    }

    private func check(
        current: String, code: Int = 200, body: String
    ) async -> UpdateStatus {
        let checker = UpdateChecker(currentVersion: current) { request in
            let response = try HTTPURLResponse(
                url: XCTUnwrap(request.url), statusCode: code,
                httpVersion: nil, headerFields: nil
            )
            return try (Data(body.utf8), XCTUnwrap(response))
        }
        return await checker.check()
    }
}
