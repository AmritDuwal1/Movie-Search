//
//  TMDBClient.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation

private struct TMDBErrorResponse: Decodable {
    let statusCode: Int?
    let statusMessage: String?
    let success: Bool?

    enum CodingKeys: String, CodingKey {
        case statusCode = "status_code"
        case statusMessage = "status_message"
        case success
    }
}

enum TMDBClientError: LocalizedError, Equatable {
    case missingCredentials
    case invalidResponse
    case httpStatus(Int, message: String?)

    var errorDescription: String? {
        switch self {
        case .missingCredentials:
            return "Missing TMDB credentials. Configure TMDB_BEARER_TOKEN or TMDB_API_KEY in the app's build settings (scheme env vars for Debug, Info.plist for Release)."
        case .invalidResponse:
            return "Invalid server response."
        case .httpStatus(let code, let message):
            let base: String
            switch code {
            case 401:
                base = "Unauthorized (HTTP 401). Your TMDB token/key is missing or invalid."
            case 429:
                base = "Rate limited (HTTP 429). Please wait and try again."
            case 500...599:
                base = "TMDB server error (HTTP \(code)). Please try again."
            default:
                base = "Request failed (HTTP \(code))."
            }
            if let message, !message.isEmpty {
                return "\(base)\n\(message)"
            }
            return base
        }
    }
}

struct TMDBClient {
    private let urlSession: URLSession
    private let credentials: TMDBCredentials

    init(urlSession: URLSession = .shared, credentials: TMDBCredentials? = TMDBConfig.credentials()) throws {
        guard let credentials else { throw TMDBClientError.missingCredentials }
        self.urlSession = urlSession
        self.credentials = credentials
    }

    func searchMovies(query: String, page: Int) async throws -> TMDBSearchResponse {
        var components = URLComponents(url: TMDBConfig.apiBaseURL.appending(path: "search/movie"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "include_adult", value: "false"),
            languageQueryItem(),
        ].compactMap { $0 } + authQueryItemsIfNeeded()

        var request = URLRequest(url: components.url!)
        applyAuthHeadersIfNeeded(&request)
        return try await perform(request)
    }

    func popularMovies(page: Int) async throws -> TMDBSearchResponse {
        try await movieList(path: "movie/popular", page: page)
    }

    func topRatedMovies(page: Int) async throws -> TMDBSearchResponse {
        try await movieList(path: "movie/top_rated", page: page)
    }

    func upcomingMovies(page: Int) async throws -> TMDBSearchResponse {
        try await movieList(path: "movie/upcoming", page: page)
    }

    func trendingMovies(timeWindow: TrendingTimeWindow = .day, page: Int) async throws -> TMDBSearchResponse {
        try await movieList(path: "trending/movie/\(timeWindow.rawValue)", page: page)
    }

    func movieDetails(movieId: Int) async throws -> TMDBMovieDetails {
        var components = URLComponents(url: TMDBConfig.apiBaseURL.appending(path: "movie/\(movieId)"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            languageQueryItem(),
            URLQueryItem(name: "append_to_response", value: "credits,videos,external_ids"),
        ].compactMap { $0 } + authQueryItemsIfNeeded()

        var request = URLRequest(url: components.url!)
        applyAuthHeadersIfNeeded(&request)
        return try await perform(request)
    }

    private func movieList(path: String, page: Int) async throws -> TMDBSearchResponse {
        var components = URLComponents(url: TMDBConfig.apiBaseURL.appending(path: path), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "page", value: String(page)),
            languageQueryItem(),
        ].compactMap { $0 } + authQueryItemsIfNeeded()

        var request = URLRequest(url: components.url!)
        applyAuthHeadersIfNeeded(&request)
        return try await perform(request)
    }

    private func languageQueryItem() -> URLQueryItem? {
        // TMDB expects BCP-47 like "en-US". Keep it conservative.
        let identifier = Locale.current.identifier
            .replacingOccurrences(of: "_", with: "-")
            .components(separatedBy: "@").first ?? "en-US"

        let parts = identifier.split(separator: "-")
        guard let lang = parts.first, lang.count >= 2 else { return nil }
        return URLQueryItem(name: "language", value: String(identifier))
    }

    private func authQueryItemsIfNeeded() -> [URLQueryItem] {
        switch credentials {
        case .apiKey(let key):
            return [URLQueryItem(name: "api_key", value: key)]
        case .bearerToken:
            return []
        }
    }

    private func applyAuthHeadersIfNeeded(_ request: inout URLRequest) {
        request.setValue("application/json", forHTTPHeaderField: "accept")
        if case .bearerToken(let token) = credentials {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
    }

    private func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await urlSession.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw TMDBClientError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            let tmdbMessage = (try? JSONDecoder().decode(TMDBErrorResponse.self, from: data))?.statusMessage
            throw TMDBClientError.httpStatus(http.statusCode, message: tmdbMessage)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

