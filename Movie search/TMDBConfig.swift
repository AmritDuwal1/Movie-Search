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
        // TMDB returns paths like "/abc123.jpg"
        let cleaned = path.hasPrefix("/") ? String(path.dropFirst()) : path
        return URL(string: "https://image.tmdb.org/t/p/\(size.rawValue)/\(cleaned)")
    }

    /// Prefer setting these at runtime via scheme environment variables or Info.plist.
    /// - `TMDB_BEARER_TOKEN`: v4 API Read Access Token
    /// - `TMDB_API_KEY`: v3 API Key
    static func credentials() -> TMDBCredentials? {
        let env = ProcessInfo.processInfo.environment
//        let envBearer = normalizeSecret(env["TMDB_BEARER_TOKEN"])
//        let envKey = normalizeSecret(env["TMDB_API_KEY"])
        
        let envBearer = "eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiJjNGRjZGIyM2NiZjMyYjQ5NmI3Y2QzMzhiMmM0NzRhYSIsIm5iZiI6MTc3MDgwMjA5OS42MzkwMDAyLCJzdWIiOiI2OThjNGJiMzVhNDBjMWNhYWNkM2E3YjgiLCJzY29wZXMiOlsiYXBpX3JlYWQiXSwidmVyc2lvbiI6MX0.yj5OFbpoPngqO_d-lvkcYNs9rS5rTZ3Zogd1Q-qjpto"
        
        let envKey = "eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiJjNGRjZGIyM2NiZjMyYjQ5NmI3Y2QzMzhiMmM0NzRhYSIsIm5iZiI6MTc3MDgwMjA5OS42MzkwMDAyLCJzdWIiOiI2OThjNGJiMzVhNDBjMWNhYWNkM2E3YjgiLCJzY29wZXMiOlsiYXBpX3JlYWQiXSwidmVyc2lvbiI6MX0.yj5OFbpoPngqO_d-lvkcYNs9rS5rTZ3Zogd1Q-qjpto"
//
//
//        let plistBearer = normalizeSecret(Bundle.main.object(forInfoDictionaryKey: "TMDB_BEARER_TOKEN") as? String)
//        let plistKey = normalizeSecret(Bundle.main.object(forInfoDictionaryKey: "TMDB_API_KEY") as? String)
//
//        // Priority: env vars (Xcode), then Info.plist (for App Store builds).
        let bearer = [envBearer].first { ($0?.isEmpty == false) } ?? nil
        let key = [envKey].first { ($0?.isEmpty == false) } ?? nil

        if let bearer, bearer.components(separatedBy: ".").count >= 3 {
            return .bearerToken(envBearer)
        }
        if let key, isLikelyAPIKey(key) {
            return .apiKey(envKey)
        }
        return nil
    }

    /// Removes copy/paste whitespace/newlines anywhere, plus common hidden characters.
    private static func normalizeSecret(_ raw: String?) -> String? {
        guard var s = raw, !s.isEmpty else { return nil }

        // Strip wrapping quotes if pasted from a shell export.
        if (s.hasPrefix("\"") && s.hasSuffix("\"")) || (s.hasPrefix("'") && s.hasSuffix("'")) {
            s = String(s.dropFirst().dropLast())
        }

        // Remove all whitespace/newlines anywhere (not just trimming).
        s = s.components(separatedBy: .whitespacesAndNewlines).joined()

        // Remove zero-width/BOM characters that sometimes sneak in.
        let disallowedScalars: Set<UnicodeScalar> = [
            "\u{200B}", // zero width space
            "\u{200C}", // zero width non-joiner
            "\u{200D}", // zero width joiner
            "\u{FEFF}", // BOM
        ]
        s.unicodeScalars.removeAll(where: { disallowedScalars.contains($0) })

        return s.isEmpty ? nil : s
    }

    private static func isLikelyAPIKey(_ s: String) -> Bool {
        // TMDB v3 key is 32 hex chars.
        guard s.count == 32 else { return false }
        return s.unicodeScalars.allSatisfy { scalar in
            ("0"..."9").contains(scalar) || ("a"..."f").contains(scalar) || ("A"..."F").contains(scalar)
        }
    }
}

enum TMDBCredentials: Equatable {
    case bearerToken(String)
    case apiKey(String)
}

