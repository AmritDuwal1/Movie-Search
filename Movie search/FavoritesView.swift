//
//  FavoritesView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import SwiftData

struct FavoritesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FavoriteMovie.addedAt, order: .reverse) private var favorites: [FavoriteMovie]

    var body: some View {
        NavigationStack {
            List {
                if favorites.isEmpty {
                    ContentUnavailableView("No Favorites", systemImage: "heart", description: Text("Save movies from the Details screen."))
                } else {
                    ForEach(favorites) { fav in
                        NavigationLink(value: fav.movieId) {
                            HStack(alignment: .top, spacing: 12) {
                                poster(for: fav)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(fav.title)
                                        .font(.headline)
                                        .lineLimit(2)
                                    if let date = fav.releaseDate, !date.isEmpty {
                                        Text(date)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete(perform: delete)
                }
            }
            .navigationTitle("Favorites")
            .navigationDestination(for: Int.self) { movieId in
                MovieDetailsView(movieId: movieId)
            }
            .toolbar {
                if !favorites.isEmpty {
                    #if os(iOS)
                    ToolbarItem(placement: .primaryAction) { EditButton() }
                    #endif
                }
            }
        }
    }

    private func poster(for favorite: FavoriteMovie) -> some View {
        let url = TMDBConfig.posterURL(path: favorite.posterPath, size: .w185)
        return AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .failure:
                placeholder
            case .empty:
                placeholder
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

    private func delete(_ offsets: IndexSet) {
        for idx in offsets {
            modelContext.delete(favorites[idx])
        }
        try? modelContext.save()
    }
}

#Preview {
    FavoritesView()
        .modelContainer(for: [CachedSearchPage.self, CachedMovieDetails.self, FavoriteMovie.self], inMemory: true)
}

