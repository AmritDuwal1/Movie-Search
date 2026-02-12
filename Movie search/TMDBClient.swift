//
//  TMDBClient.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation

enum TMDBClientError: LocalizedError, Equatable {
    case missingCredentials
    case invalidResponse
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .missingCredentials:
            return "Missing TMDB credentials. Add TMDB_BEARER_TOKEN or TMDB_API_KEY to the scheme environment variables."
        case .invalidResponse:
            return "Invalid server response."
        case .httpStatus(let code):
            return "Request failed (HTTP \(code))."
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
            URLQueryItem(name: "language", value: Locale.current.identifier.replacingOccurrences(of: "_", with: "-")),
        ] + authQueryItemsIfNeeded()

        var request = URLRequest(url: components.url!)
        applyAuthHeadersIfNeeded(&request)
        return try await perform(request)
    }

    func movieDetails(movieId: Int) async throws -> TMDBMovieDetails {
        var components = URLComponents(url: TMDBConfig.apiBaseURL.appending(path: "movie/\(movieId)"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "language", value: Locale.current.identifier.replacingOccurrences(of: "_", with: "-")),
        ] + authQueryItemsIfNeeded()

        var request = URLRequest(url: components.url!)
        applyAuthHeadersIfNeeded(&request)
        return try await perform(request)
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
            throw TMDBClientError.httpStatus(http.statusCode)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

