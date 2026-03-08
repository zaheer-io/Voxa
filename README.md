# Voxa

Voxa is a modern Flutter music streaming app powered by the public [Jamendo API](https://api.jamendo.com/v3.0/tracks).  
It includes a Spotify-inspired layout, glassmorphism UI, animated wave progress, full player, lyrics preview, suggestions, search, and settings.

## Tech Stack

- Flutter (stable)
- Dart
- Riverpod (`flutter_riverpod`)
- HTTP (`http`)
- Audio playback (`just_audio`)
- UI packages: `flutter_animate`, `flutter_svg`, `cached_network_image`, `shimmer`, `google_fonts`

## Features

- Browse Jamendo tracks with pagination
- Search by track name or artist
- Rich home layout:
  - Quick Picks
  - Suggested For You
  - Popular track list
- Bottom mini-player overlay
  - Tap or swipe up to open player
- Full player screen
  - Play / Pause / Next / Previous
  - Seek support
  - Animated wave progress bar
  - Current / total / remaining time
  - Swipe down to collapse back
- Lyrics preview panel (synced visual lines)
- Suggested next tracks from queue
- Settings screen
- Dark black-focused gradient theme

## Jamendo API

Endpoint used:

`https://api.jamendo.com/v3.0/tracks`

Client ID used in this app:

`8d7d26e3`

The app uses:

- `audio` field for playback URL
- `image` field for artwork

## Project Structure

```text
lib/
  constants/
  core/
  models/
  providers/
  screens/
  services/
  theme/
  widgets/
  main.dart
```

## Getting Started

1. Install Flutter stable SDK.
2. In project root, run:

```bash
flutter pub get
flutter run
```

## Test & Lint

```bash
flutter analyze
flutter test
```

## Notes

- No authentication/backend is required.
- This app streams public content directly from Jamendo.
- Lock screen/media notification controls are not enabled in this version.
