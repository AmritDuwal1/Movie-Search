//
//  SVGWebView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI
import WebKit

/// Minimal SVG renderer using WKWebView (no third-party deps).
struct SVGWebView: View {
    let resourceName: String
    let resourceExtension: String

    init(resourceName: String, resourceExtension: String = "svg") {
        self.resourceName = resourceName
        self.resourceExtension = resourceExtension
    }

    var body: some View {
#if os(iOS)
        SVGWebView_iOS(resourceName: resourceName, resourceExtension: resourceExtension)
#else
        SVGWebView_macOS(resourceName: resourceName, resourceExtension: resourceExtension)
#endif
    }
}

#if os(iOS)
private struct SVGWebView_iOS: UIViewRepresentable {
    let resourceName: String
    let resourceExtension: String

    func makeUIView(context: Context) -> WKWebView { makeWebView() }
    func updateUIView(_ webView: WKWebView, context: Context) {
        SVGWebViewLoader.load(resourceName: resourceName, resourceExtension: resourceExtension, into: webView)
    }
}
#else
private struct SVGWebView_macOS: NSViewRepresentable {
    let resourceName: String
    let resourceExtension: String

    func makeNSView(context: Context) -> WKWebView { makeWebView() }
    func updateNSView(_ webView: WKWebView, context: Context) {
        SVGWebViewLoader.load(resourceName: resourceName, resourceExtension: resourceExtension, into: webView)
    }
}
#endif

private func makeWebView() -> WKWebView {
    let webView = WKWebView(frame: .zero)
#if os(iOS)
    webView.isOpaque = false
    webView.backgroundColor = .clear
    webView.scrollView.isScrollEnabled = false
    webView.scrollView.bounces = false
    webView.scrollView.backgroundColor = .clear
#else
    webView.setValue(false, forKey: "drawsBackground")
#endif
    return webView
}

private enum SVGWebViewLoader {
    static func load(resourceName: String, resourceExtension: String, into webView: WKWebView) {
        guard let url = Bundle.main.url(forResource: resourceName, withExtension: resourceExtension) else {
            webView.loadHTMLString("<html><body style='margin:0;background:transparent'></body></html>", baseURL: nil)
            return
        }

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
        .background(Color.black)
}

