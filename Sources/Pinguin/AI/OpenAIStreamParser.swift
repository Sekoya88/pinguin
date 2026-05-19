import Foundation

enum OpenAIStreamParser {
    struct Chunk: Decodable {
        struct Choice: Decodable {
            struct Delta: Decodable {
                let content: String?
            }
            let delta: Delta
        }
        let choices: [Choice]
    }

    static func parse(line: String) throws -> String? {
        guard line.hasPrefix("data: ") else { return nil }
        let payload = String(line.dropFirst(6))
        if payload == "[DONE]" { return nil }
        let data = Data(payload.utf8)
        let chunk = try JSONDecoder().decode(Chunk.self, from: data)
        return chunk.choices.first?.delta.content
    }
}
