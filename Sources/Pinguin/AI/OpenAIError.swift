import Foundation

enum OpenAIError: LocalizedError {
    case missingAPIKey
    case invalidResponse
    case quotaExceeded(String)
    case rateLimited(retryAfter: TimeInterval?, detail: String)
    case http(status: Int, detail: String)
    case network(Error)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Clé API manquante — ouvre Réglages ou crée un fichier `.env` à la racine du projet."
        case .invalidResponse:
            return "Réponse invalide du serveur."
        case .quotaExceeded:
            return """
            Quota OpenAI épuisé. Ajoute un moyen de paiement ou une clé valide sur \
            https://platform.openai.com/account/billing — ou configure un autre endpoint (OpenRouter, etc.) dans Réglages.
            """
        case .rateLimited(let retry, let detail):
            if let retry, retry > 0 {
                return "Trop de requêtes — réessaie dans \(Int(ceil(retry))) s. (\(detail))"
            }
            return "Trop de requêtes, réessaie dans un instant. (\(detail))"
        case .http(401, _):
            return "Clé API invalide — vérifie Réglages ou `.env`."
        case .http(let code, let detail):
            return "Erreur API (\(code)) : \(detail)"
        case .network:
            return "Pas de connexion banquise."
        }
    }

    static func fromHTTP(status: Int, headers: [AnyHashable: Any], body: Data?) -> OpenAIError {
        let detail = APIErrorBody.parseMessage(from: body) ?? "HTTP \(status)"
        let lower = detail.lowercased()

        if status == 429 {
            if lower.contains("quota") || lower.contains("billing") || lower.contains("insufficient") {
                return .quotaExceeded(detail)
            }
            let retry = parseRetryAfter(headers: headers)
            return .rateLimited(retryAfter: retry, detail: detail)
        }

        return .http(status: status, detail: detail)
    }

    private static func parseRetryAfter(headers: [AnyHashable: Any]) -> TimeInterval? {
        for (key, value) in headers {
            guard let name = key as? String, name.lowercased() == "retry-after" else { continue }
            if let seconds = value as? String, let n = TimeInterval(seconds) { return n }
            if let n = value as? TimeInterval { return n }
            if let n = value as? Int { return TimeInterval(n) }
        }
        return nil
    }
}

private enum APIErrorBody {
    struct Envelope: Decodable {
        struct Detail: Decodable {
            let message: String
            let type: String?
            let code: String?
        }
        let error: Detail
    }

    static func parseMessage(from data: Data?) -> String? {
        guard let data, !data.isEmpty else { return nil }
        if let env = try? JSONDecoder().decode(Envelope.self, from: data) {
            return env.error.message
        }
        return String(data: data, encoding: .utf8)
    }
}
