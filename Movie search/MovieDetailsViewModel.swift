//
//  MovieDetailsViewModel.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation
import SwiftData
internal import Combine

@MainActor
final class MovieDetailsViewModel: ObservableObject {
    
    @Published private(set) var details: TMDBMovieDetails?
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var usedOfflineCache: Bool = false

    func load(movieId: Int, modelContext: ModelContext) async {
        isLoading = true
        errorMessage = nil
        usedOfflineCache = false
        defer { isLoading = false }

        do {
            let client = try TMDBClient()
            let fetched = try await client.movieDetails(movieId: movieId)
            details = fetched
            try cacheDetails(fetched, modelContext: modelContext)
        } catch {
            if Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled {
                return
            }
            if await loadCachedDetails(movieId: movieId, modelContext: modelContext) {
                usedOfflineCache = true
            } else {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    private func cacheDetails(_ details: TMDBMovieDetails, modelContext: ModelContext) throws {
        let data = try JSONEncoder().encode(details)

        let fetch = FetchDescriptor<CachedMovieDetails>(
            predicate: #Predicate { $0.movieId == details.id }
        )
        let existing = try modelContext.fetch(fetch)
        existing.forEach { modelContext.delete($0) }

        modelContext.insert(CachedMovieDetails(movieId: details.id, payload: data))
        try modelContext.save()
    }

    private func loadCachedDetails(movieId: Int, modelContext: ModelContext) async -> Bool {
        do {
            let fetch = FetchDescriptor<CachedMovieDetails>(
                predicate: #Predicate { $0.movieId == movieId },
                sortBy: [SortDescriptor(\.fetchedAt, order: .reverse)]
            )
            guard let cached = try modelContext.fetch(fetch).first else { return false }
            details = try JSONDecoder().decode(TMDBMovieDetails.self, from: cached.payload)
            return true
        } catch {
            return false
        }
    }
}

