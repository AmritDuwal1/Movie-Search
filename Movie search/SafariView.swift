//
//  SafariView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/13/26.
//

import SwiftUI
import WebKit

#if os(iOS)
import SafariServices
#endif

/// Presents a web page inside the app.
/// - iOS: SFSafariViewController
/// - macOS: WKWebView (sheet-friendly)
struct SafariView: View {
    let url: URL

    var body: some View {
#if os(iOS)
        SafariViewController(url: url)
#else
        WebView(url: url)
            .frame(minWidth: 700, minHeight: 500)
#endif
    }
}

#if os(iOS)
private struct SafariViewController: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor.tintColor
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
#endif

private struct WebView: View {
    let url: URL

    var body: some View {
#if os(iOS)
        WebView_iOS(url: url)
#else
        WebView_macOS(url: url)
#endif
    }
}

#if os(iOS)
private struct WebView_iOS: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.allowsBackForwardNavigationGestures = true
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.load(URLRequest(url: url))
    }
}
#else
private struct WebView_macOS: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.allowsBackForwardNavigationGestures = true
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        webView.load(URLRequest(url: url))
    }
}
#endif

