//
//  TMDBSettingsView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI

struct TMDBSettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var bearerToken: String = ""
    @State private var apiKey: String = ""
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Credentials") {
                    SecureField("TMDB_BEARER_TOKEN (preferred)", text: $bearerToken)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    SecureField("TMDB_API_KEY (v3)", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    Button("Save") {
                        save()
                    }
                }

                Section("Status") {
                    let hasCreds = TMDBConfig.credentials() != nil
                    HStack {
                        Text("Configured")
                        Spacer()
                        Text(hasCreds ? "Yes" : "No")
                            .foregroundStyle(hasCreds ? .green : .secondary)
                    }

                    if let message {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Tip: You can also set these in Xcode Scheme → Run → Arguments → Environment Variables.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Attribution") {
                    AttributionView()
                }

                Section {
                    Button("Clear saved credentials", role: .destructive) {
                        TMDBCredentialStore.clearBearerToken()
                        TMDBCredentialStore.clearAPIKey()
                        message = "Cleared saved credentials."
                    }
                }
            }
            .navigationTitle("TMDB Settings")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear {
                bearerToken = TMDBCredentialStore.loadBearerToken() ?? ""
                apiKey = TMDBCredentialStore.loadAPIKey() ?? ""
            }
        }
    }

    private func save() {
        let bearer = bearerToken.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)

        // Save whatever the user provided (Keychain); validation happens when building a client.
        do {
            if !bearer.isEmpty {
                try TMDBCredentialStore.saveBearerToken(bearer)
            }
            if !key.isEmpty {
                try TMDBCredentialStore.saveAPIKey(key)
            }
            message = "Saved. You can close and try searching again."
        } catch {
            message = "Failed to save: \(error.localizedDescription)"
        }
    }
}

#Preview {
    TMDBSettingsView()
}

