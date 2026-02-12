//
//  TMDBConfig.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation

enum TMDBConfig {
    static let apiBaseURL = URL(string: "https://api.themoviedb.org/3")!

    // TMDB's canonical image base URL (works without calling /configuration).
    static let imageBaseURL = URL(string: "https://image.tmdb.org/t/p")!

    enum ImageSize: String {
        case w92, w154, w185, w342, w500, w780, original
    }

    static func posterURL(path: String?, size: ImageSize) -> URL? {
        guard let path, !path.isEmpty else { return nil }
        // path is returned like "/abc123.jpg"
        return imageBaseURL
            .appending(path: size.rawValue)
            .appending(path: path.hasPrefix("/") ? String(path.dropFirst()) : path)
    }

    /// Prefer setting these at runtime via scheme environment variables or Info.plist.
    /// - `TMDB_BEARER_TOKEN`: v4 API Read Access Token
    /// - `TMDB_API_KEY`: v3 API Key
    static func credentials() -> TMDBCredentials? {
        let env = ProcessInfo.processInfo.environment
        let envBearer = env["TMDB_BEARER_TOKEN"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        let envKey = env["TMDB_API_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines)

        let plistBearer = (Bundle.main.object(forInfoDictionaryKey: "TMDB_BEARER_TOKEN") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let plistKey = (Bundle.main.object(forInfoDictionaryKey: "TMDB_API_KEY") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let bearer = [envBearer, plistBearer].first { ($0?.isEmpty == false) } ?? nil
        let key = [envKey, plistKey].first { ($0?.isEmpty == false) } ?? nil

        if let bearer {
            return .bearerToken(bearer)
        }
        if let key {
            return .apiKey(key)
        }
        return nil
    }
}

enum TMDBCredentials: Equatable {
    case bearerToken(String)
    case apiKey(String)
}

