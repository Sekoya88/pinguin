import SwiftUI

struct SettingsView: View {
    @State private var apiKey = ""
    @State private var baseURL = UserDefaults.standard.string(forKey: OpenAIConfiguration.Keys.baseURL)
        ?? OpenAIConfiguration.defaultBaseURL.absoluteString
    @State private var model = UserDefaults.standard.string(forKey: OpenAIConfiguration.Keys.model)
        ?? OpenAIConfiguration.defaultModel
    @State private var statusMessage = ""
    @State private var isTesting = false

    var onResetPosition: () -> Void

    var body: some View {
        Form {
            Section("OpenAI / compatible") {
                SecureField("Clé API", text: $apiKey)
                TextField("URL de base (API)", text: $baseURL)
                    .textFieldStyle(.roundedBorder)
                Picker("Modèle", selection: $model) {
                    Text("gpt-4o-mini").tag("gpt-4o-mini")
                    Text("gpt-4o").tag("gpt-4o")
                    Text("gpt-4.1-mini").tag("gpt-4.1-mini")
                    Text("gpt-4.1").tag("gpt-4.1")
                }
                Text("OpenRouter : URL `https://openrouter.ai/api/v1` + clé OpenRouter.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack {
                    Button("Enregistrer") { save() }
                    Button("Effacer la clé", role: .destructive) { clear() }
                    Button("Tester") { Task { await test() } }
                        .disabled(isTesting)
                }
            }

            Section("Fenêtre") {
                Button("Recentrer le pingouin") {
                    onResetPosition()
                    statusMessage = "Position réinitialisée."
                }
            }

            if !statusMessage.isEmpty {
                Section {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 340)
        .onAppear {
            DotEnvLoader.load()
            if DotEnvLoader.value("OPENAI_API_KEY") != nil {
                apiKey = ""
                statusMessage = "Clé active depuis `.env` à la racine du projet (pas de Trousseau)."
            } else {
                apiKey = KeychainStore.loadAPIKey() ?? ""
            }
            if UserDefaults.standard.string(forKey: OpenAIConfiguration.Keys.baseURL) == nil {
                baseURL = OpenAIConfiguration.defaultBaseURL.absoluteString
            }
        }
    }

    private func save() {
        do {
            try KeychainStore.saveAPIKey(apiKey.trimmingCharacters(in: .whitespacesAndNewlines))
            let trimmedBase = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            if URL(string: trimmedBase) != nil {
                UserDefaults.standard.set(trimmedBase, forKey: OpenAIConfiguration.Keys.baseURL)
            }
            UserDefaults.standard.set(model, forKey: OpenAIConfiguration.Keys.model)
            statusMessage = DotEnvLoader.value("OPENAI_API_KEY") != nil
                ? "Clé enregistrée dans le Trousseau. Note : `.env` est prioritaire tant qu'il existe."
                : "Clé enregistrée dans le Trousseau."
        } catch {
            statusMessage = "Impossible d'enregistrer la clé."
        }
    }

    private func clear() {
        KeychainStore.deleteAPIKey()
        apiKey = ""
        statusMessage = "Clé supprimée."
    }

    private func test() async {
        isTesting = true
        defer { isTesting = false }
        save()
        do {
            let ok = try await OpenAIService().testConnection()
            statusMessage = ok ? "Connexion OK — le chat devrait répondre." : "Connexion sans réponse."
        } catch {
            statusMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
