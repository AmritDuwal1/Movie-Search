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
    @State private var selectedTrailer: TMDBVideo?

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

    private var imdbURL: URL? {
        guard let imdbId = viewModel.details?.externalIds?.imdbId, !imdbId.isEmpty else { return nil }
        return URL(string: "https://www.imdb.com/title/\(imdbId)/")
    }

    private var cast: [TMDBCastMember] {
        viewModel.details?.credits?.cast ?? []
    }

    private var videos: [TMDBVideo] {
        viewModel.details?.videos?.results ?? []
    }

    private var youtubeTrailers: [TMDBVideo] {
        videos.filter {
            $0.site.caseInsensitiveCompare("YouTube") == .orderedSame &&
            $0.type.caseInsensitiveCompare("Trailer") == .orderedSame
        }
    }

    var body: some View {
        List {
            if viewModel.usedOfflineCache {
                Section {
                    Text("Offline mode: showing cached details.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                poster
                Text(displayTitle)
                    .font(.title2.bold())

                if let date = displayReleaseDate, !date.isEmpty {
                    Text(date)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if let details = viewModel.details {
                Section("Rating") {
                    HStack {
                        Text("TMDB")
                        Spacer()
                        Text(String(format: "%.1f / 10", details.voteAverage ?? 0))
                            .monospacedDigit()
                    }
                    if let count = details.voteCount, count > 0 {
                        Text("\(count) votes")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Details") {
                    if let runtime = details.runtime {
                        LabeledContent("Runtime", value: "\(runtime) min")
                    }
                    if let genres = details.genres, !genres.isEmpty {
                        LabeledContent("Genres", value: genres.map(\.name).joined(separator: ", "))
                    }
                    if let imdbURL {
                        Link("Open in IMDb", destination: imdbURL)
                    }
                }

                if !cast.isEmpty {
                    Section("Top cast") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(cast.sorted(by: { ($0.order ?? 9999) < ($1.order ?? 9999) }).prefix(12))) { member in
                                    VStack(alignment: .leading, spacing: 6) {
                                        castProfileImage(for: member)
                                            .frame(width: 92, height: 92)
                                            .clipShape(RoundedRectangle(cornerRadius: 16))
                                        Text(member.name)
                                            .font(.footnote.weight(.semibold))
                                            .lineLimit(2)
                                            .frame(width: 92, alignment: .leading)
                                        if let character = member.character, !character.isEmpty {
                                            Text(character)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                                .frame(width: 92, alignment: .leading)
                                        }
                                    }
                                }
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                        NavigationLink("See full cast") {
                            CastView(cast: cast)
                        }
                    }
                }

                if !youtubeTrailers.isEmpty {
                    Section("Trailers") {
                        ForEach(youtubeTrailers.prefix(5)) { trailer in
                            Button {
                                selectedTrailer = trailer
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "play.circle.fill")
                                        .foregroundStyle(.tint)
                                        .font(.system(size: 22))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(trailer.name)
                                            .font(.headline)
                                            .lineLimit(2)
                                        Text("YouTube")
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
            
            Section("Overview") {
                if let overview = displayOverview, !overview.isEmpty {
                    Text(overview)
                        .font(.body)
                } else if viewModel.details != nil || favoriteEntry != nil {
                    Text("No overview available.")
                        .foregroundStyle(.secondary)
                }
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        #else
        .listStyle(.inset)
        #endif
        .overlay {
            if viewModel.isLoading && viewModel.details == nil && favoriteEntry == nil {
                ProgressView("Loading…")
            }
        }
        .navigationTitle("Details")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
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
        .sheet(item: $selectedTrailer) { trailer in
            SafariView(url: youtubeWatchURL(forKey: trailer.key))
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
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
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

    private func castProfileImage(for member: TMDBCastMember) -> some View {
        let url = TMDBConfig.posterURL(path: member.profilePath, size: .w185)
        return AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                castPlaceholder
            case .empty:
                castPlaceholder.overlay(ProgressView().controlSize(.small))
            @unknown default:
                castPlaceholder
            }
        }
    }

    private var castPlaceholder: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "person.fill")
                    .foregroundStyle(.secondary)
            }
    }

    private func youtubeWatchURL(forKey key: String) -> URL {
        URL(string: "https://www.youtube.com/watch?v=\(key)")!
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

