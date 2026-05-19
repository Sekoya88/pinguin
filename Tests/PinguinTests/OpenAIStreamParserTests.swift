import XCTest
@testable import Pinguin

final class OpenAIStreamParserTests: XCTestCase {
    func testParsesContentDelta() throws {
        let line = #"data: {"choices":[{"delta":{"content":"Bonjour"}}]}"#
        let delta = try OpenAIStreamParser.parse(line: line)
        XCTAssertEqual(delta, "Bonjour")
    }

    func testDoneLineReturnsNil() throws {
        XCTAssertNil(try OpenAIStreamParser.parse(line: "data: [DONE]"))
    }
}
