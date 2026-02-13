//
//  ContentView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            MovieSearchView()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }

            FavoritesView()
                .tabItem {
                    Label("Favorites", systemImage: "heart.fill")
                }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [RecentSearchQuery.self, CachedSearchPage.self, CachedMovieDetails.self, CachedMovieListPage.self, FavoriteMovie.self], inMemory: true)
}
