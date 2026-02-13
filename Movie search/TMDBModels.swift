//
//  TMDBModels.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation

struct TMDBSearchResponse: Codable, Sendable {
    let page: Int
    let results: [TMDBMovieSummary]
    let totalPages: Int
    let totalResults: Int

    enum CodingKeys: String, CodingKey {
        case page
        case results
        case totalPages = "total_pages"
        case totalResults = "total_results"
    }
}

struct TMDBMovieSummary: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let title: String
    let overview: String?
    let releaseDate: String?
    let posterPath: String?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case overview
        case releaseDate = "release_date"
        case posterPath = "poster_path"
    }
}

struct TMDBGenre: Codable, Hashable, Sendable {
    let id: Int
    let name: String
}

struct TMDBCredits: Codable, Hashable, Sendable {
    let cast: [TMDBCastMember]
}

struct TMDBCastMember: Codable, Identifiable, Hashable, Sendable {
    // TMDB person id
    let id: Int
    let name: String
    let character: String?
    let profilePath: String?
    let order: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case character
        case profilePath = "profile_path"
        case order
    }
}

struct TMDBVideos: Codable, Hashable, Sendable {
    let results: [TMDBVideo]
}

struct TMDBVideo: Codable, Identifiable, Hashable, Sendable {
    // Use key as stable id
    var id: String { key }

    let key: String
    let name: String
    let site: String
    let type: String
    let official: Bool?

    enum CodingKeys: String, CodingKey {
        case key
        case name
        case site
        case type
        case official
    }
}

struct TMDBExternalIDs: Codable, Hashable, Sendable {
    let imdbId: String?

    enum CodingKeys: String, CodingKey {
        case imdbId = "imdb_id"
    }
}

struct TMDBMovieDetails: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let title: String
    let overview: String?
    let releaseDate: String?
    let posterPath: String?
    let runtime: Int?
    let genres: [TMDBGenre]?
    let voteAverage: Double?
    let voteCount: Int?

    // appended responses
    let credits: TMDBCredits?
    let videos: TMDBVideos?
    let externalIds: TMDBExternalIDs?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case overview
        case releaseDate = "release_date"
        case posterPath = "poster_path"
        case runtime
        case genres
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case credits
        case videos
        case externalIds = "external_ids"
    }
}

