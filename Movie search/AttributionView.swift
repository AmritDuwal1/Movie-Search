//
//  AttributionView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI

struct AttributionView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Spacer()
                SVGWebView(resourceName: "tmdb_blue_long")
                    .frame(width: 220, height: 30)
                Spacer()
            }

            Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Link("themoviedb.org", destination: URL(string: "https://www.themoviedb.org")!)
                .font(.footnote)
        }
        .accessibilityElement(children: .contain)
        .padding(.vertical, 6)
    }
}

#Preview {
    Form {
        Section("Attribution") {
            AttributionView()
        }
    }
}

