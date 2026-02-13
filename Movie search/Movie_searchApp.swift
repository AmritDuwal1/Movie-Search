//
//  Movie_searchApp.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import SwiftData
import Foundation

@main
struct Movie_searchApp: App {
    init() {
        // keep posters available when offline (if previously loaded).
        URLCache.shared = URLCache(
            memoryCapacity: 50 * 1024 * 1024,
            diskCapacity: 250 * 1024 * 1024,
            diskPath: "tmdb-url-cache"
        )
    }

    var sharedModelContainer: ModelContainer = {
        // Avoid CoreData/SwiftData warnings on first launch by ensuring
        // Application Support exists before the persistent store is created.
        do {
            let appSupport = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            try FileManager.default.createDirectory(at: appSupport, withIntermediateDirectories: true)
        } catch {
            // If this fails, SwiftData may still recover, but we'll avoid crashing here.
        }

        let schema = Schema([
            RecentSearchQuery.self,
            CachedSearchPage.self,
            CachedMovieDetails.self,
            CachedMovieListPage.self,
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
