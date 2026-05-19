import Foundation

struct ChatTurn: Codable, Equatable {
    let role: String
    let content: String
}

struct OpenAIService {
    let configuration: OpenAIConfiguration

    init(configuration: OpenAIConfiguration) {
        self.configuration = configuration
    }

    init() {
        if let config = OpenAIConfiguration.current() {
            self.init(configuration: config)
        } else {
            self.init(configuration: OpenAIConfiguration(
                apiKey: "",
                baseURL: OpenAIConfiguration.defaultBaseURL,
                model: OpenAIConfiguration.defaultModel
            ))
        }
    }

    func streamChat(messages: [ChatTurn]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    try await streamWithRetry(messages: messages) { delta in
                        continuation.yield(delta)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    func testConnection() async throws -> Bool {
        var received = false
        let turns = [
            ChatTurn(role: "system", content: PenguinPersona.systemPrompt),
            ChatTurn(role: "user", content: "Dis juste « coucou »."),
        ]
        for try await _ in streamChat(messages: turns) {
            received = true
            break
        }
        return received
    }

    // MARK: - Private

    private func streamWithRetry(
        messages: [ChatTurn],
        maxAttempts: Int = 3,
        onDelta: (String) -> Void
    ) async throws {
        var attempt = 0
        while true {
            attempt += 1
            do {
                try await performStream(messages: messages, onDelta: onDelta)
                return
            } catch let error as OpenAIError {
                if case .rateLimited(let retry, _) = error, attempt < maxAttempts {
                    let wait = retry ?? Double(attempt) * 2.0
                    try await Task.sleep(for: .seconds(min(wait, 30)))
                    continue
                }
                throw error
            }
        }
    }

    private func performStream(
        messages: [ChatTurn],
        onDelta: (String) -> Void
    ) async throws {
        guard let apiKey = OpenAIConfiguration.resolveAPIKey(), !apiKey.isEmpty else {
            throw OpenAIError.missingAPIKey
        }

        var request = URLRequest(url: configuration.chatCompletionsURL)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "model": configuration.model,
            "stream": true,
            "messages": messages.map { ["role": $0.role, "content": $0.content] },
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw OpenAIError.invalidResponse
        }

        guard http.statusCode == 200 else {
            let body = try await readErrorBody(from: bytes, status: http.statusCode)
            throw OpenAIError.fromHTTP(status: http.statusCode, headers: http.allHeaderFields, body: body)
        }

        for try await line in bytes.lines {
            if let delta = try OpenAIStreamParser.parse(line: line) {
                onDelta(delta)
            }
        }
    }

    private func readErrorBody(from bytes: URLSession.AsyncBytes, status: Int) async throws -> Data? {
        guard status != 200 else { return nil }
        var data = Data()
        for try await byte in bytes {
            data.append(byte)
            if data.count > 16_384 { break }
        }
        return data.isEmpty ? nil : data
    }
}
