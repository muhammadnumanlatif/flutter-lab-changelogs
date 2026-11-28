# Changelog

All notable changes to **Smart Changelogs Explorer** (`flutter-lab-changelogs`) by **flutter-lab.com** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-11-29
### Added
- 4-tier resilient `SmartChangelogRepository` with `CircuitBreaker` automatic switchover (`Changelogs.md` -> `GitHub Raw/Releases` -> `deps.dev` / `pub.dev` / `npm` / `PyPI` -> `LocalCacheStore` & `starter_projects.json`).
- `KeepAChangelogParser` and `SemVerAnalyzer` with breaking-change/CVE detection and cross-version `UpgradeImpactReport` Markdown export.
- Material 3 Android & iOS mobile UI (`Explore`, `Project Detail`, `Upgrade Impact`, `Watchlist`, `API Health Diagnostics`) with `flutter-lab.com` branding and `flutter-lab-light-logo.png`.
- 60–120fps motion system with `GlassSurface`, `DraggableScrollableSheet` spring physics, `flutter_animate`, and Rive state-machine widgets with Reduce Motion support.
- Unit, repository fallback, and widget test suites (`flutter analyze` & `flutter test`).
