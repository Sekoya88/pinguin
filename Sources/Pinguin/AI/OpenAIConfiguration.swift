import Foundation

/// Clé, endpoint et modèle — `.env` d'abord (sans Trousseau), puis Réglages.
struct OpenAIConfiguration: Equatable {
    var apiKey: String
    var baseURL: URL
    var model: String

    static let defaultBaseURL = URL(string: "https://api.openai.com/v1")!
    static let defaultModel = "gpt-4o-mini"

    var chatCompletionsURL: URL {
        let base = baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return URL(string: "\(base)/chat/completions")!
    }

    static func current() -> OpenAIConfiguration? {
        guard let apiKey = resolveAPIKey(), !apiKey.isEmpty else { return nil }

        let baseString =
            DotEnvLoader.value("OPENAI_BASE_URL")
            ?? UserDefaults.standard.string(forKey: Keys.baseURL)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .nonEmpty
            ?? ProcessInfo.processInfo.environment["OPENAI_BASE_URL"]?
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .nonEmpty
            ?? defaultBaseURL.absoluteString

        guard let baseURL = URL(string: baseString) else { return nil }

        let model =
            DotEnvLoader.value("OPENAI_MODEL")
            ?? UserDefaults.standard.string(forKey: Keys.model)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .nonEmpty
            ?? ProcessInfo.processInfo.environment["OPENAI_MODEL"]?
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .nonEmpty
            ?? defaultModel

        return OpenAIConfiguration(apiKey: apiKey, baseURL: baseURL, model: model)
    }

    /// Ordre : `.env` → variables d'env → Trousseau (uniquement si pas de `.env`).
    static func resolveAPIKey() -> String? {
        DotEnvLoader.load()
        if let fromFile = DotEnvLoader.value("OPENAI_API_KEY") { return fromFile }
        if let env = ProcessInfo.processInfo.environment["OPENAI_API_KEY"]?
            .trimmingCharacters(in: .whitespacesAndNewlines), !env.isEmpty {
            return env
        }
        return KeychainStore.loadAPIKey()?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
    }

    static func bootstrapFromEnvironment() {
        DotEnvLoader.ensureApplicationSupportDirectory()
        DotEnvLoader.load()

        if let path = DotEnvLoader.envFilePath {
            fputs("🐧 Config: \(path)\n", stderr)
        } else {
            fputs("🐧 Config: Réglages ou ~/Library/Application Support/Pinguin/.env\n", stderr)
        }

        if let base = DotEnvLoader.value("OPENAI_BASE_URL")
            ?? ProcessInfo.processInfo.environment["OPENAI_BASE_URL"]?.nonEmpty {
            UserDefaults.standard.set(base, forKey: Keys.baseURL)
        }

        if let model = DotEnvLoader.value("OPENAI_MODEL")
            ?? ProcessInfo.processInfo.environment["OPENAI_MODEL"]?.nonEmpty {
            UserDefaults.standard.set(model, forKey: Keys.model)
        } else if UserDefaults.standard.string(forKey: Keys.model) == nil {
            UserDefaults.standard.set(defaultModel, forKey: Keys.model)
        }
    }

    enum Keys {
        static let baseURL = "openAIBaseURL"
        static let model = "openAIModel"
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
