import 'dart:convert';

import '../../../core/config/api_config.dart';
import '../../../core/network/http_client_factory.dart';
import '../../../core/parser/semver_analyzer.dart';
import '../domain/change_category.dart';
import '../domain/changelog_project.dart';
import '../domain/release_entry.dart';
import 'changelog_source.dart';

/// Tier 3a free API adapter using Google Open Source Insights (deps.dev v3).
class DepsDevSource implements ChangelogSource {
  DepsDevSource({
    required HttpClientFactory httpClient,
    SemVerAnalyzer analyzer = const SemVerAnalyzer(),
  })  : _http = httpClient,
        _analyzer = analyzer;

  final HttpClientFactory _http;
  final SemVerAnalyzer _analyzer;

  static const Set<String> _supportedSystems = {
    'npm',
    'pypi',
    'maven',
    'go',
    'cargo',
    'rubygems',
  };

  @override
  DataSourceType get sourceType => DataSourceType.depsDev;

  @override
  bool supports(String query, {String? ecosystem}) {
    if (query.trim().contains('/')) {
      return ecosystem == 'go' || ecosystem == 'npm';
    }
    if (ecosystem == null || ecosystem == 'auto') return true;
    return _supportedSystems.contains(ecosystem.toLowerCase());
  }

  @override
  Future<ChangelogProject?> fetchProject(
    String query, {
    String? ecosystem,
    String? githubToken,
  }) async {
    final pkg = query.trim();
    final system = _resolveSystem(ecosystem);
    final encodedPkg = Uri.encodeComponent(pkg);
    final uri = Uri.parse(
      '${ApiConfig.depsDevBaseUrl}/systems/$system/packages/$encodedPkg',
    );

    final response = await _http.get(uri);
    if (response.statusCode == 404) return null;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('deps.dev HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final versions = decoded['versions'] as List<dynamic>? ?? const [];
    if (versions.isEmpty) return null;

    final entries = <ReleaseEntry>[];
    for (final raw in versions.reversed.take(20)) {
      final map = raw as Map<String, dynamic>;
      final versionKey = map['versionKey'] as Map<String, dynamic>?;
      final version = versionKey?['version'] as String? ?? '';
      if (version.isEmpty) continue;

      final publishedAt =
          DateTime.tryParse(map['publishedAt'] as String? ?? '');
      final advisories = map['advisoryKeys'] as List<dynamic>? ?? const [];
      final hasSecurity = advisories.isNotEmpty;

      entries.add(
        ReleaseEntry(
          version: version,
          releaseDate: publishedAt,
          bumpType: _analyzer.classifyBump(version),
          hasSecurityFixes: hasSecurity,
          changes: [
            ChangeItem(
              category:
                  hasSecurity ? ChangeCategory.security : ChangeCategory.changed,
              description: hasSecurity
                  ? 'Published $version (${advisories.length} advisory reference(s) tracked on deps.dev).'
                  : 'Published $version on $system registry.',
              isSecurityRelated: hasSecurity,
            ),
          ],
        ),
      );
    }

    if (entries.isEmpty) return null;

    return ChangelogProject(
      id: '$system:$pkg'.toLowerCase(),
      name: pkg,
      ecosystem: system,
      description: 'Version & advisory history from Google deps.dev.',
      latestVersion: entries.first.version,
      releases: entries,
      sourceType: DataSourceType.depsDev,
      fetchedAt: DateTime.now(),
    );
  }

  String _resolveSystem(String? ecosystem) {
    final lower = (ecosystem ?? 'npm').toLowerCase();
    return _supportedSystems.contains(lower) ? lower : 'npm';
  }
}
