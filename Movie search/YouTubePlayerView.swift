//
//  YouTubePlayerView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import WebKit

struct YouTubePlayerView: View {
    let videoKey: String
    let title: String

    var body: some View {
        VideoWebView(url: embedURL)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .ignoresSafeArea(edges: .bottom)
    }

    private var embedURL: URL {
        // Plays inside the app via YouTube embed.
        URL(string: "https://www.youtube.com/embed/\(videoKey)?playsinline=1&modestbranding=1&rel=0")!
    }
}

private struct VideoWebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        if #available(iOS 10.0, *) {
            config.mediaTypesRequiringUserActionForPlayback = []
        }

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = false
        webView.scrollView.isScrollEnabled = false
        webView.isOpaque = false
        webView.backgroundColor = .black
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let request = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 30)
        webView.load(request)
    }
}

#Preview {
    NavigationStack {
        YouTubePlayerView(videoKey: "dQw4w9WgXcQ", title: "Trailer")
    }
}

