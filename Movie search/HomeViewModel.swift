//
//  HomeViewModel.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation
import SwiftData
internal import Combine

@MainActor
final class HomeViewModel: ObservableObject {
    @Published private(set) var trending: [TMDBMovieSummary] = []
    @Published private(set) var popular: [TMDBMovieSummary] = []
    @Published private(set) var topRated: [TMDBMovieSummary] = []
    @Published private(set) var upcoming: [TMDBMovieSummary] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var usedOfflineCache: Bool = false

    func load(modelContext: ModelContext, forceRefresh: Bool = false) async {
        guard TMDBConfig.credentials() != nil else {
            errorMessage = TMDBClientError.missingCredentials.localizedDescription
            return
        }

        isLoading = true
        errorMessage = nil
        usedOfflineCache = false
        defer { isLoading = false }

        do {
            let client = try TMDBClient()
            async let t = client.trendingMovies(page: 1)
            async let p = client.popularMovies(page: 1)
            async let r = client.topRatedMovies(page: 1)
            async let u = client.upcomingMovies(page: 1)

            let (tr, pop, top, up) = try await (t, p, r, u)
            trending = tr.results
            popular = pop.results
            topRated = top.results
            upcoming = up.results

            try cacheList(tr, listKey: MovieListType.trendingDay.cacheKey, modelContext: modelContext)
            try cacheList(pop, listKey: MovieListType.popular.cacheKey, modelContext: modelContext)
            try cacheList(top, listKey: MovieListType.topRated.cacheKey, modelContext: modelContext)
            try cacheList(up, listKey: MovieListType.upcoming.cacheKey, modelContext: modelContext)
        } catch {
            // Offline fallback: attempt to load cached pages.
            let loadedTrending = await loadCachedList(
                listKey: MovieListType.trendingDay.cacheKey,
                page: 1,
                modelContext: modelContext,
                assignTo: \.trending
            )
            let loadedPopular = await loadCachedList(
                listKey: MovieListType.popular.cacheKey,
                page: 1,
                modelContext: modelContext,
                assignTo: \.popular
            )
            let loadedTopRated = await loadCachedList(
                listKey: MovieListType.topRated.cacheKey,
                page: 1,
                modelContext: modelContext,
                assignTo: \.topRated
            )
            let loadedUpcoming = await loadCachedList(
                listKey: MovieListType.upcoming.cacheKey,
                page: 1,
                modelContext: modelContext,
                assignTo: \.upcoming
            )

            let loadedAny = loadedTrending || loadedPopular || loadedTopRated || loadedUpcoming

            usedOfflineCache = loadedAny
            if !loadedAny {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    private func cacheList(_ response: TMDBSearchResponse, listKey: String, modelContext: ModelContext) throws {
        let data = try JSONEncoder().encode(response)

        let fetch = FetchDescriptor<CachedMovieListPage>(
            predicate: #Predicate { $0.listKey == listKey && $0.page == response.page }
        )
        let existing = try modelContext.fetch(fetch)
        existing.forEach { modelContext.delete($0) }

        modelContext.insert(CachedMovieListPage(listKey: listKey, page: response.page, totalPages: response.totalPages, payload: data))
        try modelContext.save()
    }

    private func loadCachedList(
        listKey: String,
        page: Int,
        modelContext: ModelContext,
        assignTo keyPath: ReferenceWritableKeyPath<HomeViewModel, [TMDBMovieSummary]>
    ) async -> Bool {
        do {
            let fetch = FetchDescriptor<CachedMovieListPage>(
                predicate: #Predicate { $0.listKey == listKey && $0.page == page },
                sortBy: [SortDescriptor(\.fetchedAt, order: .reverse)]
            )
            guard let cached = try modelContext.fetch(fetch).first else { return false }
            let decoded = try JSONDecoder().decode(TMDBSearchResponse.self, from: cached.payload)
            self[keyPath: keyPath] = decoded.results
            return true
        } catch {
            return false
        }
    }
}

