import XCTest
@testable import Pinguin

final class OpenAIErrorTests: XCTestCase {
    func testQuotaErrorFrom429Body() {
        let json = """
        {"error":{"message":"You exceeded your current quota, please check your plan and billing details.","type":"insufficient_quota","code":"insufficient_quota"}}
        """.data(using: .utf8)
        let err = OpenAIError.fromHTTP(status: 429, headers: [:], body: json)
        guard case .quotaExceeded = err else {
            return XCTFail("expected quotaExceeded, got \(err)")
        }
    }

    func testRateLimitWithRetryAfter() {
        let json = """
        {"error":{"message":"Rate limit reached","type":"rate_limit"}}
        """.data(using: .utf8)
        let err = OpenAIError.fromHTTP(
            status: 429,
            headers: ["Retry-After": "12"],
            body: json
        )
        guard case .rateLimited(let retry, _) = err else {
            return XCTFail("expected rateLimited")
        }
        XCTAssertEqual(retry, 12)
    }
}
