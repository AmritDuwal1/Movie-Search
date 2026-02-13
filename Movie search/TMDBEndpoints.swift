//
//  TMDBEndpoints.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation

enum TrendingTimeWindow: String, Sendable {
    case day
    case week
}

enum MovieListType: String, CaseIterable, Sendable {
    case trendingDay = "trending_day"
    case popular = "popular"
    case topRated = "top_rated"

    var title: String {
        switch self {
        case .trendingDay: return "Trending"
        case .popular: return "Popular"
        case .topRated: return "Top Rated"
        }
    }

    var cacheKey: String { rawValue }
}

