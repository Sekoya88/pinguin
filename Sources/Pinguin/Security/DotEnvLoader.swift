import Foundation

/// Lit `.env` du projet — pas de popup Trousseau (contrairement à `security add-generic-password`).
enum DotEnvLoader {
    nonisolated(unsafe) private static var values: [String: String]?
    nonisolated(unsafe) private static var loadedPath: String?

    static func load() {
        if values != nil { return }
        guard let path = resolvePath(),
              let text = try? String(contentsOf: path, encoding: .utf8) else {
            values = [:]
            return
        }
        loadedPath = path.path
        values = parse(text)
    }

    static func value(_ key: String) -> String? {
        load()
        return values?[key]?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
    }

    static var envFilePath: String? {
        load()
        return loadedPath
    }

    // MARK: -

    static func applicationSupportEnvURL() -> URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Pinguin", isDirectory: true)
            .appendingPathComponent(".env")
    }

    static func ensureApplicationSupportDirectory() {
        let dir = applicationSupportEnvURL().deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    private static func resolvePath() -> URL? {
        if let stored = UserDefaults.standard.string(forKey: "dotEnvPath") {
            let url = URL(fileURLWithPath: stored)
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }

        let support = applicationSupportEnvURL()
        if FileManager.default.fileExists(atPath: support.path) { return support }

        var dir = URL(fileURLWithPath: Bundle.main.bundlePath)
        for _ in 0..<8 {
            let candidate = dir.appendingPathComponent(".env")
            if FileManager.default.fileExists(atPath: candidate.path) { return candidate }
            dir.deleteLastPathComponent()
        }
        return nil
    }

    private static func parse(_ text: String) -> [String: String] {
        var out: [String: String] = [:]
        for line in text.split(whereSeparator: \.isNewline) {
            var s = String(line).trimmingCharacters(in: .whitespaces)
            if s.isEmpty || s.hasPrefix("#") { continue }
            if s.hasPrefix("export ") { s = String(s.dropFirst(7)).trimmingCharacters(in: .whitespaces) }
            guard let eq = s.firstIndex(of: "=") else { continue }
            let key = String(s[..<eq]).trimmingCharacters(in: .whitespaces)
            var val = String(s[s.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if (val.hasPrefix("\"") && val.hasSuffix("\"")) || (val.hasPrefix("'") && val.hasSuffix("'")) {
                val = String(val.dropFirst().dropLast())
            }
            out[key] = val
        }
        return out
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
