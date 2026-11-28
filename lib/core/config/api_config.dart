/// Central configuration for API endpoints, timeouts, and flutter-lab.com branding.
///
/// Buyers can customize endpoints, branding, and circuit-breaker thresholds here
/// without touching repository or UI code.
class ApiConfig {
  const ApiConfig._();

  // Brand & Author Attribution
  static const String appName = 'Smart Changelogs Explorer';
  static const String authorName = 'flutter-lab.com';
  static const String authorUrl = 'https://flutter-lab.com';
  static const String repoUrl =
      'https://github.com/muhammadnumanlatif/flutter-lab-changelogs';
  static const String logoAssetPath = 'assets/images/flutter-lab-light-logo.png';
  static const String starterSeedAssetPath =
      'assets/seed/starter_projects.json';

  // Primary & Alternative Free Public API Base URLs (No API Key Required)
  static const String changelogsMdBaseUrl = 'https://changelogs.md';
  static const String githubApiBaseUrl = 'https://api.github.com';
  static const String githubRawBaseUrl = 'https://raw.githubusercontent.com';
  static const String depsDevBaseUrl = 'https://api.deps.dev/v3';
  static const String pubDevBaseUrl = 'https://pub.dev/api';
  static const String npmRegistryBaseUrl = 'https://registry.npmjs.org';
  static const String pypiBaseUrl = 'https://pypi.org/pypi';

  // Network & Circuit-Breaker Tuning
  static const Duration requestTimeout = Duration(seconds: 4);
  static const int circuitFailureThreshold = 2;
  static const Duration circuitCooldown = Duration(minutes: 5);
  static const Duration cacheTtl = Duration(hours: 6);

  // HTTP Identification
  static const String userAgent =
      'FlutterLabChangelogs/1.0 (https://flutter-lab.com)';
}
