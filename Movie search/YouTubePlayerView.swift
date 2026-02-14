//
//  YouTubePlayerView.swift
//  Movie search
//
//  Cross-platform fallback player: opens YouTube inside the app using SafariView.
//

import SwiftUI

struct YouTubePlayerView: View {
    let videoKey: String
    let title: String

    var body: some View {
        SafariView(url: youtubeURL(forKey: videoKey))
            .navigationTitle(title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
    }

    private func youtubeURL(forKey key: String) -> URL {
        URL(string: "https://www.youtube.com/watch?v=\(key)")!
    }
}

#Preview {
    NavigationStack {
        YouTubePlayerView(videoKey: "dQw4w9WgXcQ", title: "Trailer")
    }
}

