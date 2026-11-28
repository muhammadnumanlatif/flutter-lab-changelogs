<div align="center">
  <div style="background:#0F172A;display:inline-block;padding:16px 28px;border-radius:18px;margin-bottom:16px;">
    <img src="assets/images/flutter-lab-light-logo.png" alt="flutter-lab.com logo" width="64" height="64" />
  </div>
  <h1>Smart Changelogs Explorer</h1>
  <p><strong>Resilient, multi-API open-source changelog &amp; SemVer upgrade tracker for Android &amp; iOS</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.32.5%2B-02569B?logo=flutter&logoColor=white" alt="Flutter 3.32.5+" />
    <img src="https://img.shields.io/badge/Platforms-Android%20%7C%20iOS-10B981" alt="Android | iOS" />
    <img src="https://img.shields.io/badge/Architecture-Circuit%20Breaker%20%2B%20Offline-2563EB" alt="Resilient Architecture" />
    <img src="https://img.shields.io/badge/Author-flutter--lab.com-0F172A" alt="Author flutter-lab.com" />
    <img src="https://img.shields.io/badge/License-MIT-green" alt="MIT License" />
  </p>
</div>

---

## Why Smart Changelogs Explorer?

Public changelog aggregators like `changelogs.md` can experience intermittent downtime (~60% uptime). **Smart Changelogs Explorer** solves this with a **4-tier Circuit-Breaker Source Router** that automatically switches to free, no-key alternative APIs (`GitHub Releases / raw CHANGELOG.md`, `Google deps.dev`, `pub.dev`, `npm Registry`, and `PyPI`) and persistent offline caching—so users never hit a dead screen.

### Key Features

| Feature | Description |
| :--- | :--- |
| **4-Tier Free-API Switchover** | Automatically routes around `changelogs.md` outages using `GitHub`, `deps.dev`, `pub.dev`, `npm`, `PyPI`, and offline cache. |
| **Keep-a-Changelog & SemVer Engine** | Parses standard and non-standard Markdown into typed `Added`, `Changed`, `Deprecated`, `Removed`, `Fixed`, and `Security` items. |
| **Breaking & CVE Risk Detection** | Highlights `BREAKING`, `deprecated`, `removed`, `migration`, and `CVE-` advisories automatically. |
| **Cross-Version Upgrade Impact** | Pick any `From` → `To` version to aggregate all intermediate changes into a deduplicated Markdown migration digest. |
| **60–120fps Motion & Rive Rigs** | Material 3 frosted-glass surfaces, spring sheets, `Hero` transitions, and interactive Rive state machines with Reduce Motion support. |
| **Watchlist & API Diagnostics** | Pin favorite packages, track release cadence, and inspect live latency/circuit-breaker states per provider. |

---

## Multi-API Fallback Architecture

```mermaid
flowchart LR
    A[User Search / Refresh] --> B{Local Cache Valid?}
    B -- Yes --> Z[Return Cached Project]
    B -- No --> C{CircuitBreaker: Tier 1}
    C -- Closed --> D[changelogs.md API]
    D -- Success --> Z
    D -- Timeout / 5xx --> E[Tier 2: GitHub Raw CHANGELOG.md & Releases]
    C -- Open / Bypassed --> E
    E -- Found --> Z
    E -- Not Found / Error --> F[Tier 3: deps.dev / pub.dev / npm / PyPI]
    F -- Found --> Z
    F -- Offline / Error --> G[Tier 4: Stale Cache & Bundled Seed]
    G --> Z
```

---

## Free Public APIs Supported (No API Key Required)

| Provider | Tier | Base Endpoint | Ecosystems |
| :--- | :--- | :--- | :--- |
| **Changelogs.md** | Primary (Tier 1) | `https://changelogs.md/api/v1` | Open-source projects |
| **GitHub Raw & Releases** | Fallback (Tier 2) | `https://raw.githubusercontent.com` & `https://api.github.com` | Any `owner/repo` |
| **Google deps.dev v3** | Fallback (Tier 3a) | `https://api.deps.dev/v3` | npm, PyPI, Maven, Go, Cargo, RubyGems |
| **pub.dev API** | Fallback (Tier 3b) | `https://pub.dev/api` | Dart & Flutter |
| **npm Registry** | Fallback (Tier 3b) | `https://registry.npmjs.org` | JavaScript & TypeScript |
| **PyPI JSON API** | Fallback (Tier 3b) | `https://pypi.org/pypi` | Python |

---

## Quick Start (Android & iOS)

```bash
# 1. Clone the repository
git clone https://github.com/muhammadnumanlatif/flutter-lab-changelogs.git
cd flutter-lab-changelogs

# 2. Install dependencies
flutter pub get

# 3. Run on Android or iOS simulator/device
flutter run

# 4. Run static analysis and all unit/repository/widget tests
flutter analyze && flutter test
```

---

## Project Structure & Rebranding

<details>
<summary>Click to expand folder structure</summary>

```text
android/                            # Android native project
ios/                                # iOS native project (iOS 15.0+)
lib/
├── main.dart                       # App entrypoint
├── app.dart                        # Material 3 shell, NavigationBar, theme toggle
├── core/
│   ├── config/api_config.dart      # Central endpoints, timeouts & flutter-lab.com branding
│   ├── network/                    # HttpClientFactory & CircuitBreaker
│   ├── parser/                     # KeepAChangelogParser & SemVerAnalyzer
│   ├── storage/                    # LocalCacheStore (SharedPreferences)
│   ├── theme/motion_tokens.dart    # Spring physics, glassmorphism & Reduce Motion
│   └── widgets/                    # RiveStateController, GlassSurface, Rive rigs
└── features/
    ├── projects/                   # Domain models, 4-tier sources, Explore, Detail, Upgrade Impact
    ├── watchlist/                  # Pinned repos & release cadence
    └── diagnostics/                # Live API health & routing mode overrides
assets/
├── animations/                     # Interactive Rive (.riv) rigs
├── images/flutter-lab-light-logo.png
└── seed/starter_projects.json      # Bundled offline catalog
docs/
├── index.html                      # Buyer-ready offline documentation
└── CODESTER_LISTING.md             # Marketplace listing copy & disclosures
```

</details>

- **Rebranding**: Update `lib/core/config/api_config.dart`, `lib/core/theme/motion_tokens.dart`, and replace `assets/images/flutter-lab-light-logo.png`. Full step-by-step instructions are in [`docs/index.html`](docs/index.html).

---

<div align="center">
  Built with Flutter by <a href="https://flutter-lab.com"><strong>flutter-lab.com</strong></a> • Licensed under the <a href="LICENSE">MIT License</a>
</div>
