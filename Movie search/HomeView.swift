//
//  HomeView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel = HomeViewModel()

    @State private var showErrorAlert: Bool = false

    // Search suggestions state
    @State private var searchText: String = ""
    @State private var suggestions: [TMDBMovieSummary] = []
    @State private var suggestionTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if viewModel.usedOfflineCache {
                        Text("Offline mode: showing cached lists.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                    }

                    featuredRow(title: "Trending", movies: viewModel.trending, listType: .trendingDay)
                    posterRow(title: "Popular", movies: viewModel.popular, listType: .popular)
                    posterRow(title: "Top Rated", movies: viewModel.topRated, listType: .topRated)
                    posterRow(title: "Coming Soon", movies: viewModel.upcoming, listType: .upcoming)
                }
                .padding(.vertical)
            }
            .navigationTitle("Home")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        AboutView()
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("About")
                }
            }
            .searchable(text: $searchText, prompt: "Search movies")
            .searchSuggestions {
                if !suggestions.isEmpty {
                    ForEach(suggestions.prefix(8)) { movie in
                        NavigationLink(value: movie.id) {
                            Text(movie.title)
                        }
                    }
                    NavigationLink {
                        MovieSearchView(initialQuery: searchText)
                    } label: {
                        Text("See all results for “\(searchText)”")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .onChange(of: searchText) { _, newValue in
                updateSuggestions(for: newValue)
            }
            .navigationDestination(for: Int.self) { movieId in
                MovieDetailsView(movieId: movieId)
            }
            .refreshable {
                await viewModel.load(modelContext: modelContext, forceRefresh: true)
            }
            .task {
                await viewModel.load(modelContext: modelContext)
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
    }

    @ViewBuilder
    private func featuredRow(title: String, movies: [TMDBMovieSummary], listType: MovieListType) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            header(title: title, listType: listType)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(movies.prefix(12)) { movie in
                        NavigationLink(value: movie.id) {
                            FeaturedCard(movie: movie)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    @ViewBuilder
    private func posterRow(title: String, movies: [TMDBMovieSummary], listType: MovieListType) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            header(title: title, listType: listType)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(movies.prefix(15)) { movie in
                        NavigationLink(value: movie.id) {
                            PosterCard(movie: movie)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private func header(title: String, listType: MovieListType) -> some View {
        HStack {
            Text(title)
                .font(.title3.bold())
            Spacer()
            NavigationLink("See all") {
                MovieListView(listType: listType)
            }
            .font(.subheadline)
        }
        .padding(.horizontal)
    }

    private func updateSuggestions(for text: String) {
        suggestionTask?.cancel()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            suggestions = []
            return
        }

        suggestionTask = Task {
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled else { return }
            do {
                let client = try TMDBClient()
                let response = try await client.searchMovies(query: trimmed, page: 1)
                if Task.isCancelled { return }
                suggestions = response.results
            } catch {
                if Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled {
                    return
                }
                suggestions = []
            }
        }
    }
}

private struct FeaturedCard: View {
    let movie: TMDBMovieSummary

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            PosterImage(path: movie.posterPath)
                .frame(width: 180, height: 270)
                .clipShape(RoundedRectangle(cornerRadius: 18))

            LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: 18))

            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                if let date = movie.releaseDate, !date.isEmpty {
                    Text(date)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .padding(12)
        }
        .shadow(radius: 6, y: 4)
    }
}

private struct PosterCard: View {
    let movie: TMDBMovieSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PosterImage(path: movie.posterPath)
                .frame(width: 120, height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            Text(movie.title)
                .font(.footnote.weight(.semibold))
                .lineLimit(2)
                .frame(width: 120, alignment: .leading)
        }
    }
}

private struct PosterImage: View {
    let path: String?

    var body: some View {
        let url = TMDBConfig.posterURL(path: path, size: .w342)
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                placeholder
            case .empty:
                placeholder.overlay(ProgressView().controlSize(.small))
            @unknown default:
                placeholder
            }
        }
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "film")
                    .foregroundStyle(.secondary)
            }
    }
}

#Preview {
    HomeView()
        .modelContainer(for: [RecentSearchQuery.self, CachedSearchPage.self, CachedMovieDetails.self, CachedMovieListPage.self, FavoriteMovie.self], inMemory: true)
}

