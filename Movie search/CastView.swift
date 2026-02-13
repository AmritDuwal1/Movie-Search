//
//  CastView.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import SwiftUI

struct CastView: View {
    let cast: [TMDBCastMember]

    var body: some View {
        List {
            ForEach(cast.sorted(by: { ($0.order ?? 9999) < ($1.order ?? 9999) })) { member in
                HStack(alignment: .top, spacing: 12) {
                    profileImage(for: member)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(member.name)
                            .font(.headline)
                        if let character = member.character, !character.isEmpty {
                            Text(character)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Cast")
    }

    private func profileImage(for member: TMDBCastMember) -> some View {
        let url = TMDBConfig.posterURL(path: member.profilePath, size: .w185)
        return AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                placeholder
            case .empty:
                placeholder.overlay(ProgressView().controlSize(.small))
            @unknown default:
                placeholder
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "person.fill")
                    .foregroundStyle(.secondary)
            }
    }
}

#Preview {
    NavigationStack {
        CastView(cast: [
            TMDBCastMember(id: 1, name: "Actor", character: "Character", profilePath: nil, order: 0),
        ])
    }
}

