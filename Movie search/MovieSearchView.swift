//
//  MovieSearchView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import SwiftData

struct MovieSearchView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecentSearchQuery.lastSearchedAt, order: .reverse) private var recentSearches: [RecentSearchQuery]
    @StateObject private var viewModel = MovieSearchViewModel()

    @State private var showErrorAlert: Bool = false
    @State private var showAbout: Bool = false

    private let initialQuery: String?

    init(initialQuery: String? = nil) {
        self.initialQuery = initialQuery
    }

    var body: some View {
        NavigationStack {
            List {
                if viewModel.usedOfflineCache {
                    Section {
                        Text("Offline mode: showing cached results.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                if viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !recentSearches.isEmpty {
                    Section("Recent searches") {
                        ForEach(recentSearches.prefix(10), id: \.query) { recent in
                            Button {
                                Task {
                                    // Prefer cache-first; if online, the normal search will refresh it.
                                    if !(await viewModel.loadCachedFirstPage(query: recent.query, modelContext: modelContext)) {
                                        await viewModel.searchFirstPage(modelContext: modelContext)
                                    }
                                }
                            } label: {
                                Text(recent.query)
                            }
                            .foregroundStyle(.primary)
                        }
                    }
                }

                Section {
                    ForEach(viewModel.movies) { movie in
                        NavigationLink(value: movie.id) {
                            MovieRowView(movie: movie)
                                .task {
                                    await viewModel.loadNextPageIfNeeded(currentMovie: movie, modelContext: modelContext)
                                }
                        }
                    }

                    if viewModel.isLoadingNextPage {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                    }
                }
            }
            .overlay {
                if viewModel.isLoading && viewModel.movies.isEmpty {
                    ProgressView("Searching…")
                } else if TMDBConfig.credentials() == nil {
                    ContentUnavailableView(
                        "TMDB Credentials Needed",
                        systemImage: "key.fill",
                        description: Text("This app needs a TMDB credential configured by the developer (via Xcode scheme env vars or Info.plist at build time).")
                    )
                } else if !viewModel.isLoading && viewModel.movies.isEmpty && !viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ContentUnavailableView("No Results", systemImage: "film", description: Text("Try a different title."))
                } else if viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ContentUnavailableView("Search Movies", systemImage: "magnifyingglass", description: Text("Type a title to get started."))
                }
            }
            .navigationTitle("Movies")
            .navigationDestination(for: Int.self) { movieId in
                MovieDetailsView(movieId: movieId)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAbout = true
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("About")
                }
            }
            .searchable(text: Binding(
                get: { viewModel.query },
                set: { viewModel.onQueryChanged($0, modelContext: modelContext) }
            ), prompt: "Search by title")
            .onChange(of: viewModel.errorMessage) { _, newValue in
                showErrorAlert = (newValue != nil)
            }
            .alert("Something went wrong", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "Unknown error")
            }
            .task {
                // Offline mode on launch: show last cached search if available.
                if let initialQuery, !initialQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    viewModel.query = initialQuery
                    await viewModel.searchFirstPage(modelContext: modelContext)
                } else if viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    await viewModel.loadMostRecentCachedSearch(modelContext: modelContext)
                }
            }
            .sheet(isPresented: $showAbout) {
                AboutView()
            }
        }
    }
}

private struct MovieRowView: View {
    let movie: TMDBMovieSummary

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            poster
            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.headline)
                    .lineLimit(2)

                if let releaseDate = movie.releaseDate, !releaseDate.isEmpty {
                    Text(releaseDate)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var poster: some View {
        let url = TMDBConfig.posterURL(path: movie.posterPath, size: .w185)
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .failure:
                placeholder
            case .empty:
                placeholder
                    .overlay(ProgressView().controlSize(.small))
            @unknown default:
                placeholder
            }
        }
        .frame(width: 60, height: 90)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "film")
                    .foregroundStyle(.secondary)
            }
    }
}

#Preview {
    MovieSearchView()
        .modelContainer(for: [CachedSearchPage.self, CachedMovieDetails.self, FavoriteMovie.self], inMemory: true)
}

