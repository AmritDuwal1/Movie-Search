//
//  PersistenceModels.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation
import SwiftData

/// Track recent searches so we can present cached content on launch (offline-first).
@Model
final class RecentSearchQuery {
    @Attribute(.unique)
    var query: String

    var lastSearchedAt: Date

    init(query: String, lastSearchedAt: Date = Date()) {
        self.query = query
        self.lastSearchedAt = lastSearchedAt
    }
}

/// Cached TMDB search response for a (query,page) pair.
@Model
final class CachedSearchPage {
    var query: String
    var page: Int
    var totalPages: Int
    var fetchedAt: Date

    /// Encoded `TMDBSearchResponse`.
    @Attribute(.externalStorage)
    var payload: Data

    init(query: String, page: Int, totalPages: Int, fetchedAt: Date = Date(), payload: Data) {
        self.query = query
        self.page = page
        self.totalPages = totalPages
        self.fetchedAt = fetchedAt
        self.payload = payload
    }
}

/// Cached TMDB movie details.
@Model
final class CachedMovieDetails {
    var movieId: Int
    var fetchedAt: Date

    /// Encoded `TMDBMovieDetails`.
    @Attribute(.externalStorage)
    var payload: Data

    init(movieId: Int, fetchedAt: Date = Date(), payload: Data) {
        self.movieId = movieId
        self.fetchedAt = fetchedAt
        self.payload = payload
    }
}

/// Cached curated movie lists like Trending/Popular/Top Rated for offline use.
@Model
final class CachedMovieListPage {
    /// e.g. "trending_day", "popular", "top_rated"
    var listKey: String
    var page: Int
    var totalPages: Int
    var fetchedAt: Date

    /// Encoded `TMDBSearchResponse` (same paging shape).
    @Attribute(.externalStorage)
    var payload: Data

    init(listKey: String, page: Int, totalPages: Int, fetchedAt: Date = Date(), payload: Data) {
        self.listKey = listKey
        self.page = page
        self.totalPages = totalPages
        self.fetchedAt = fetchedAt
        self.payload = payload
    }
}

/// Local favorites list entry (offline-first).
@Model
final class FavoriteMovie {
    @Attribute(.unique)
    var movieId: Int

    var title: String
    var releaseDate: String?
    var posterPath: String?
    var overview: String?
    var addedAt: Date

    init(movieId: Int, title: String, releaseDate: String? = nil, posterPath: String? = nil, overview: String? = nil, addedAt: Date = Date()) {
        self.movieId = movieId
        self.title = title
        self.releaseDate = releaseDate
        self.posterPath = posterPath
        self.overview = overview
        self.addedAt = addedAt
    }
}

