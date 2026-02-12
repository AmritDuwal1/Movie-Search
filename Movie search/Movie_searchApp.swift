//
//  Movie_searchApp.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import SwiftData

@main
struct Movie_searchApp: App {
    init() {
        // Helps keep posters available when offline (if previously loaded).
        URLCache.shared = URLCache(
            memoryCapacity: 50 * 1024 * 1024,
            diskCapacity: 250 * 1024 * 1024,
            diskPath: "tmdb-url-cache"
        )
    }

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            RecentSearchQuery.self,
            CachedSearchPage.self,
            CachedMovieDetails.self,
            FavoriteMovie.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
