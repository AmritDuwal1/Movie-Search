## Decisions & Trade-offs

### Architecture

- **SwiftUI + MVVM**:
  - `MovieSearchView` + `MovieSearchViewModel`
  - `MovieDetailsView` + `MovieDetailsViewModel`
  - `FavoritesView` reads from persistence directly
- **Networking**: small `TMDBClient` wrapper around `URLSession` with typed models.

### Credentials / security

- Credentials are loaded from **scheme environment variables** (preferred for local dev) or `Info.plist` keys.
- The repo intentionally avoids including secrets. If a credential is leaked, rotate it in TMDB.

### Offline mode & caching

Requirements ask for offline use and persistence across launches.

- **SwiftData persistence** stores:
  - `CachedSearchPage` keyed by `(query, page)`
  - `CachedMovieDetails` keyed by `movieId`
  - `RecentSearchQuery` so the app can show previously fetched content on launch
  - `FavoriteMovie` for a fully offline favorites list
- **UX**:
  - Search screen shows “Offline mode” hint when serving cached data.
  - On launch, the app loads the most recent cached search (if present) even before any new query is typed.
  - Details screen falls back to favorite data if a network fetch fails.

### Images offline

Search/details payloads are persisted, but posters are network images.

- The app increases `URLCache` capacity to improve the chance posters remain available offline after being viewed once.
- A full custom disk image cache wasn’t added to keep the solution small and readable.

### Pagination

- Pagination is triggered when the last list row appears and `currentPage < totalPages`.

### Error handling

- Missing credentials: friendly error message instructing how to add env vars.
- Network/HTTP errors: displayed via alert; cached data is used when available.

