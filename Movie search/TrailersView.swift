//
//  TrailersView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI

struct TrailersView: View {
    let videos: [TMDBVideo]

    private var trailers: [TMDBVideo] {
        videos.filter {
            $0.site.caseInsensitiveCompare("YouTube") == .orderedSame &&
            $0.type.caseInsensitiveCompare("Trailer") == .orderedSame
        }
    }

    var body: some View {
        List {
            if trailers.isEmpty {
                ContentUnavailableView("No Trailers", systemImage: "play.rectangle", description: Text("No YouTube trailers were found for this movie."))
            } else {
                ForEach(trailers) { video in
                    Link(destination: youtubeURL(forKey: video.key)) {
                        HStack(spacing: 12) {
                            Image(systemName: "play.circle.fill")
                                .foregroundStyle(.tint)
                                .font(.system(size: 22))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(video.name)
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
        .navigationTitle("Trailers")
    }

    private func youtubeURL(forKey key: String) -> URL {
        URL(string: "https://www.youtube.com/watch?v=\(key)")!
    }
}

#Preview {
    NavigationStack {
        TrailersView(videos: [
            TMDBVideo(key: "abc", name: "Trailer", site: "YouTube", type: "Trailer", official: true),
        ])
    }
}

