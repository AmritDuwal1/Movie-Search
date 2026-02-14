## Movie Search (iOS)

SwiftUI app using TMDB to browse trending/popular/top rated/upcoming movies, search, view rich details (cast, IMDb link, trailers), cache results for offline use, and save favorites.

## Requirements

- Xcode 16+
- TMDB credential (v4 **API Read Access Token** preferred, or v3 **API Key**)

## Setup (important: don’t commit secrets)

This project intentionally does **not** hardcode credentials in source code.

### Debug (run from Xcode)

Add one of these to your scheme environment variables:

- `TMDB_BEARER_TOKEN` (preferred)
- `TMDB_API_KEY`

Xcode: Product → Scheme → Edit Scheme… → Run → Arguments → Environment Variables.

### App Store / Release builds (required)

App Store users will **not** have scheme environment variables. For Release builds this project embeds credentials into the generated Info.plist using **build-setting substitution**:

- In Target Build Settings (User-Defined) set **Release**:
  - `TMDB_BEARER_TOKEN = <your token>` (or `TMDB_API_KEY`)
- The build uses:
  - `INFOPLIST_KEY_TMDB_BEARER_TOKEN = $(TMDB_BEARER_TOKEN)`
  - `INFOPLIST_KEY_TMDB_API_KEY = $(TMDB_API_KEY)`

You can set these in CI with `xcodebuild` user-defined settings, so the secret never lands in git.

Security note: if a token/key is ever leaked, **rotate/revoke** it in TMDB.

## Build & Run

- Open `Movie search.xcodeproj`
- Select an iOS Simulator / device
- Run

## Attribution

This app shows TMDB attribution in **About** (Home → info button).

