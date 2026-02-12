//
//  MovieDetailsView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import SwiftData

struct MovieDetailsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var favorites: [FavoriteMovie]

    let movieId: Int
    @StateObject private var viewModel = MovieDetailsViewModel()
    @State private var showErrorAlert: Bool = false

    private var favoriteEntry: FavoriteMovie? {
        favorites.first(where: { $0.movieId == movieId })
    }

    private var isFavorite: Bool {
        favorites.contains(where: { $0.movieId == movieId })
    }

    private var displayTitle: String {
        viewModel.details?.title ?? favoriteEntry?.title ?? "Movie"
    }

    private var displayReleaseDate: String? {
        viewModel.details?.releaseDate ?? favoriteEntry?.releaseDate
    }

    private var displayOverview: String? {
        viewModel.details?.overview ?? favoriteEntry?.overview
    }

    private var displayPosterPath: String? {
        viewModel.details?.posterPath ?? favoriteEntry?.posterPath
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if viewModel.usedOfflineCache {
                    Text("Offline mode: showing cached details.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                poster

                Text(displayTitle)
                    .font(.title2.bold())

                if let date = displayReleaseDate, !date.isEmpty {
                    Text(date)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if let overview = displayOverview, !overview.isEmpty {
                    Text("Overview")
                        .font(.headline)
                        .padding(.top, 4)
                    Text(overview)
                        .font(.body)
                } else if viewModel.details != nil || favoriteEntry != nil {
                    Text("No overview available.")
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .overlay {
            if viewModel.isLoading && viewModel.details == nil && favoriteEntry == nil {
                ProgressView("Loading…")
            }
        }
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    toggleFavorite()
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                }
                .accessibilityLabel(isFavorite ? "Remove from Favorites" : "Add to Favorites")
            }
        }
        .task {
            await viewModel.load(movieId: movieId, modelContext: modelContext)
        }
        .onChange(of: viewModel.errorMessage) { _, newValue in
            showErrorAlert = (newValue != nil)
        }
        .alert("Something went wrong", isPresented: $showErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "Unknown error")
        }
    }

    @ViewBuilder
    private var poster: some View {
        let url = TMDBConfig.posterURL(path: displayPosterPath, size: .w500)
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .failure:
                placeholderPoster
            case .empty:
                placeholderPoster
                    .overlay(ProgressView().controlSize(.small))
            @unknown default:
                placeholderPoster
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 320)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var placeholderPoster: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "film")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
            }
    }

    private func toggleFavorite() {
        if let existing = favorites.first(where: { $0.movieId == movieId }) {
            modelContext.delete(existing)
            try? modelContext.save()
            return
        }

        guard let details = viewModel.details else { return }
        modelContext.insert(
            FavoriteMovie(
                movieId: details.id,
                title: details.title,
                releaseDate: details.releaseDate,
                posterPath: details.posterPath,
                overview: details.overview
            )
        )
        try? modelContext.save()
    }
}

#Preview {
    NavigationStack {
        MovieDetailsView(movieId: 550)
    }
    .modelContainer(for: [CachedSearchPage.self, CachedMovieDetails.self, FavoriteMovie.self], inMemory: true)
}

