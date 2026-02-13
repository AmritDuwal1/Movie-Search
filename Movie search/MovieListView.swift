//
//  MovieListView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import SwiftData

struct MovieListView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel: MovieListViewModel

    @State private var showErrorAlert: Bool = false

    init(listType: MovieListType) {
        _viewModel = StateObject(wrappedValue: MovieListViewModel(listType: listType))
    }

    var body: some View {
        List {
            if viewModel.usedOfflineCache {
                Section {
                    Text("Offline mode: showing cached results.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            ForEach(viewModel.movies) { movie in
                NavigationLink(value: movie.id) {
                    HStack(alignment: .top, spacing: 12) {
                        poster(for: movie)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(movie.title)
                                .font(.headline)
                                .lineLimit(2)
                            if let date = movie.releaseDate, !date.isEmpty {
                                Text(date)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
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
        .navigationTitle(viewModel.listType.title)
        .navigationDestination(for: Int.self) { movieId in
            MovieDetailsView(movieId: movieId)
        }
        .overlay {
            if viewModel.isLoading && viewModel.movies.isEmpty {
                ProgressView("Loading…")
            }
        }
        .task {
            await viewModel.loadFirstPage(modelContext: modelContext)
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

    private func poster(for movie: TMDBMovieSummary) -> some View {
        let url = TMDBConfig.posterURL(path: movie.posterPath, size: .w185)
        return AsyncImage(url: url) { phase in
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
    NavigationStack {
        MovieListView(listType: .popular)
    }
    .modelContainer(for: [RecentSearchQuery.self, CachedSearchPage.self, CachedMovieDetails.self, CachedMovieListPage.self, FavoriteMovie.self], inMemory: true)
}

