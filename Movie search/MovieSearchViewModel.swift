//
//  MovieSearchViewModel.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation
import SwiftData
internal import Combine

@MainActor
final class MovieSearchViewModel: ObservableObject {
    @Published var query: String = ""
    @Published private(set) var movies: [TMDBMovieSummary] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var isLoadingNextPage: Bool = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var usedOfflineCache: Bool = false

    private(set) var currentPage: Int = 0
    private(set) var totalPages: Int = 1

    private var searchTask: Task<Void, Never>?

    func onQueryChanged(_ newValue: String, modelContext: ModelContext) {
        query = newValue
        searchTask?.cancel()

        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            reset()
            return
        }

        // Debounce
        searchTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            await self?.searchFirstPage(modelContext: modelContext)
        }
    }

    func searchFirstPage(modelContext: ModelContext) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            reset()
            return
        }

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
            let response = try await client.searchMovies(query: trimmed, page: 1)
            movies = response.results
            currentPage = response.page
            totalPages = response.totalPages
            try cacheSearchPage(response, query: trimmed, modelContext: modelContext)
            try upsertRecentSearch(query: trimmed, modelContext: modelContext)
        } catch {
            // Typing fast cancels in-flight searches. This is expected and should not surface to the user.
            if Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled {
                return
            }
            if await loadCachedSearchPage(query: trimmed, page: 1, modelContext: modelContext) {
                usedOfflineCache = true
                try? upsertRecentSearch(query: trimmed, modelContext: modelContext)
            } else {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    /// Offline-first: load the most recent cached search page (if any) without making a network call.
    func loadMostRecentCachedSearch(modelContext: ModelContext) async {
        guard movies.isEmpty else { return }
        do {
            let fetch = FetchDescriptor<RecentSearchQuery>(
                sortBy: [SortDescriptor(\.lastSearchedAt, order: .reverse)]
            )
            guard let recent = try modelContext.fetch(fetch).first else { return }
            _ = await loadCachedFirstPage(query: recent.query, modelContext: modelContext)
        } catch {
            // ignore
        }
    }

    func loadCachedFirstPage(query: String, modelContext: ModelContext) async -> Bool {
        self.query = query
        if await loadCachedSearchPage(query: query, page: 1, modelContext: modelContext) {
            usedOfflineCache = true
            currentPage = 1
            return true
        }
        return false
    }

    func loadNextPageIfNeeded(currentMovie: TMDBMovieSummary, modelContext: ModelContext) async {
        guard !isLoadingNextPage else { return }
        guard currentPage < totalPages else { return }
        guard let last = movies.last, last.id == currentMovie.id else { return }

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isLoadingNextPage = true
        defer { isLoadingNextPage = false }

        let nextPage = currentPage + 1
        do {
            let client = try TMDBClient()
            let response = try await client.searchMovies(query: trimmed, page: nextPage)
            currentPage = response.page
            totalPages = response.totalPages
            movies.append(contentsOf: response.results)
            try cacheSearchPage(response, query: trimmed, modelContext: modelContext)
        } catch {
            if Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled {
                return
            }
            // Try cached page (offline mode)
            if await loadCachedSearchPage(query: trimmed, page: nextPage, modelContext: modelContext, append: true) {
                usedOfflineCache = true
                currentPage = nextPage
            }
        }
    }

    func reset() {
        movies = []
        currentPage = 0
        totalPages = 1
        errorMessage = nil
        usedOfflineCache = false
    }

    private func cacheSearchPage(_ response: TMDBSearchResponse, query: String, modelContext: ModelContext) throws {
        let encoder = JSONEncoder()
        let data = try encoder.encode(response)

        let fetch = FetchDescriptor<CachedSearchPage>(
            predicate: #Predicate { $0.query == query && $0.page == response.page }
        )
        let existing = try modelContext.fetch(fetch)
        existing.forEach { modelContext.delete($0) }

        modelContext.insert(
            CachedSearchPage(query: query, page: response.page, totalPages: response.totalPages, payload: data)
        )
        try modelContext.save()
    }

    func loadCachedSearchPage(query: String, page: Int, modelContext: ModelContext, append: Bool = false) async -> Bool {
        do {
            let fetch = FetchDescriptor<CachedSearchPage>(
                predicate: #Predicate { $0.query == query && $0.page == page },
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

    private func upsertRecentSearch(query: String, modelContext: ModelContext) throws {
        let fetch = FetchDescriptor<RecentSearchQuery>(predicate: #Predicate { $0.query == query })
        if let existing = try modelContext.fetch(fetch).first {
            existing.lastSearchedAt = Date()
        } else {
            modelContext.insert(RecentSearchQuery(query: query))
        }
        try modelContext.save()
    }
}

