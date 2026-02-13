//
//  SVGWebView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import WebKit

/// Minimal SVG renderer using WKWebView (no third-party deps).
struct SVGWebView: UIViewRepresentable {
    let resourceName: String
    let resourceExtension: String

    init(resourceName: String, resourceExtension: String = "svg") {
        self.resourceName = resourceName
        self.resourceExtension = resourceExtension
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.backgroundColor = .clear
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard let url = Bundle.main.url(forResource: resourceName, withExtension: resourceExtension) else {
            webView.loadHTMLString("<html><body style='margin:0;background:transparent'></body></html>", baseURL: nil)
            return
        }

        // Render SVG in a transparent HTML wrapper.
        let html = """
        <html>
          <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0" />
            <style>
              html, body { margin:0; padding:0; background: transparent; }
              object { width: 100%; height: 100%; }
            </style>
          </head>
          <body>
            <object type="image/svg+xml" data="\(url.lastPathComponent)"></object>
          </body>
        </html>
        """
        webView.loadHTMLString(html, baseURL: url.deletingLastPathComponent())
    }
}

#Preview {
    SVGWebView(resourceName: "tmdb_blue_long")
        .frame(width: 220, height: 30)
        .padding()
        .background(.black)
}

