# Codester.com Listing Copy — Smart Changelogs Explorer

- **Author:** flutter-lab.com
- **Category:** Mobile Apps / Flutter / Android & iOS
- **Title:** Smart Changelogs Explorer — Multi-API Flutter App (Android & iOS) with Offline Cache & SemVer Upgrade Diff

## Short Description
Track open-source changelogs, breaking changes, and CVE security fixes on Android & iOS with automatic free-API switchover (`Changelogs.md`, `GitHub`, `deps.dev`, `pub.dev`, `npm`, `PyPI`), offline caching, SemVer upgrade diffing, and 60–120fps Material 3 + Rive motion.

## Key Features
- **Resilient 4-Tier Circuit Breaker**: Automatically switches to free, no-key alternative APIs whenever `changelogs.md` is offline or slow.
- **Keep-a-Changelog & SemVer Parser**: Categorizes `Added`, `Changed`, `Deprecated`, `Removed`, `Fixed`, and `Security` entries.
- **Cross-Version Upgrade Impact**: Compare any `From` -> `To` version and share/copy a deduplicated Markdown migration digest.
- **Watchlist & Release Cadence**: Pin favorite repositories/packages with haptic feedback and release frequency tracking.
- **API Health Diagnostics**: Live provider status, latency, routing mode overrides (`Auto`, `Force Alternative APIs`, `Offline Only`), and optional GitHub PAT support.
- **60–120fps Motion & Rive Rigs**: Frosted-glass headers, spring sheets, `Hero` transitions, `flutter_animate`, and Rive state-machine widgets with Reduce Motion support.
- **Clean Architecture & Tested**: Includes unit, mocked fallback repository, and widget tests (`flutter analyze` clean).

## Supported Platforms
- Android (API 21+)
- iOS (15.0+)

## Third-Party APIs & Packages Disclosure
- **APIs (Free, No Key Required):** `changelogs.md`, `raw.githubusercontent.com`, `api.github.com`, `api.deps.dev`, `pub.dev/api`, `registry.npmjs.org`, `pypi.org`.
- **Flutter Packages:** `http`, `shared_preferences`, `flutter_markdown`, `pub_semver`, `rive`, `flutter_animate`, `share_plus`.
