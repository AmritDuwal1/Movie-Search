//
//  MovieListViewModel.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation
import SwiftData
internal import Combine

@MainActor
final class MovieListViewModel: ObservableObject {
    @Published private(set) var movies: [TMDBMovieSummary] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var isLoadingNextPage: Bool = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var usedOfflineCache: Bool = false

    private(set) var currentPage: Int = 0
    private(set) var totalPages: Int = 1

    let listType: MovieListType

    init(listType: MovieListType) {
        self.listType = listType
    }

    func loadFirstPage(modelContext: ModelContext) async {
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
            let response = try await fetch(page: 1, client: client)
            movies = response.results
            currentPage = response.page
            totalPages = response.totalPages
            try cache(response, modelContext: modelContext)
        } catch {
            if Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled {
                return
            }
            if await loadCached(page: 1, modelContext: modelContext, append: false) {
                usedOfflineCache = true
                currentPage = 1
            } else {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func loadNextPageIfNeeded(currentMovie: TMDBMovieSummary, modelContext: ModelContext) async {
        guard !isLoadingNextPage else { return }
        guard currentPage < totalPages else { return }
        guard let last = movies.last, last.id == currentMovie.id else { return }

        isLoadingNextPage = true
        defer { isLoadingNextPage = false }

        let next = currentPage + 1
        do {
            let client = try TMDBClient()
            let response = try await fetch(page: next, client: client)
            currentPage = response.page
            totalPages = response.totalPages
            movies.append(contentsOf: response.results)
            try cache(response, modelContext: modelContext)
        } catch {
            if Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled {
                return
            }
            if await loadCached(page: next, modelContext: modelContext, append: true) {
                usedOfflineCache = true
                currentPage = next
            }
        }
    }

    private func fetch(page: Int, client: TMDBClient) async throws -> TMDBSearchResponse {
        switch listType {
        case .trendingDay:
            return try await client.trendingMovies(page: page)
        case .popular:
            return try await client.popularMovies(page: page)
        case .topRated:
            return try await client.topRatedMovies(page: page)
        case .upcoming:
            return try await client.upcomingMovies(page: page)
        }
    }

    private func cache(_ response: TMDBSearchResponse, modelContext: ModelContext) throws {
        let data = try JSONEncoder().encode(response)
        let listKey = listType.cacheKey

        let fetch = FetchDescriptor<CachedMovieListPage>(
            predicate: #Predicate { $0.listKey == listKey && $0.page == response.page }
        )
        let existing = try modelContext.fetch(fetch)
        existing.forEach { modelContext.delete($0) }

        modelContext.insert(CachedMovieListPage(listKey: listKey, page: response.page, totalPages: response.totalPages, payload: data))
        try modelContext.save()
    }

    private func loadCached(page: Int, modelContext: ModelContext, append: Bool) async -> Bool {
        do {
            let listKey = listType.cacheKey
            let fetch = FetchDescriptor<CachedMovieListPage>(
                predicate: #Predicate { $0.listKey == listKey && $0.page == page },
                sortBy: [SortDescriptor(\.fetchedAt, order: .reverse)]
            )
            guard let cached = try modelContext.fetch(fetch).first else { return false }
            let decoded = try JSONDecoder().decode(TMDBSearchResponse.self, from: cached.payload)
            totalPages = decoded.totalPages
            if append {
                movies.append(contentsOf: decoded.results)
            } else {
                movies = decoded.results
            }
            return true
        } catch {
            return false
        }
    }
}

