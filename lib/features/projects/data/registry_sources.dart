import 'dart:convert';

import '../../../core/config/api_config.dart';
import '../../../core/network/http_client_factory.dart';
import '../../../core/parser/semver_analyzer.dart';
import '../domain/change_category.dart';
import '../domain/changelog_project.dart';
import '../domain/release_entry.dart';
import 'changelog_source.dart';

/// Tier 3b free ecosystem registry adapters: pub.dev, npm, and PyPI.
class PubDevSource implements ChangelogSource {
  PubDevSource({
    required HttpClientFactory httpClient,
    SemVerAnalyzer analyzer = const SemVerAnalyzer(),
  })  : _http = httpClient,
        _analyzer = analyzer;

  final HttpClientFactory _http;
  final SemVerAnalyzer _analyzer;

  @override
  DataSourceType get sourceType => DataSourceType.pubDev;

  @override
  bool supports(String query, {String? ecosystem}) {
    if (query.trim().contains('/')) return false;
    return ecosystem == null || ecosystem == 'auto' || ecosystem == 'pub.dev';
  }

  @override
  Future<ChangelogProject?> fetchProject(
    String query, {
    String? ecosystem,
    String? githubToken,
  }) async {
    final pkg = query.trim().toLowerCase();
    final uri = Uri.parse('${ApiConfig.pubDevBaseUrl}/packages/$pkg');
    final response = await _http.get(uri);

    if (response.statusCode == 404) return null;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('pub.dev HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final versions = decoded['versions'] as List<dynamic>? ?? const [];
    final latest = decoded['latest'] as Map<String, dynamic>?;
    final pubspec = latest?['pubspec'] as Map<String, dynamic>?;

    final entries = versions.reversed.take(20).map((raw) {
      final map = raw as Map<String, dynamic>;
      final version = map['version'] as String? ?? '0.0.0';
      final published = DateTime.tryParse(map['published'] as String? ?? '');
      return ReleaseEntry(
        version: version,
        releaseDate: published,
        bumpType: _analyzer.classifyBump(version),
        changes: [
          ChangeItem(
            category: ChangeCategory.changed,
            description: 'Published Dart/Flutter package v$version on pub.dev.',
          ),
        ],
      );
    }).toList();

    if (entries.isEmpty) return null;

    return ChangelogProject(
      id: 'pub:$pkg',
      name: decoded['name'] as String? ?? pkg,
      ecosystem: 'pub.dev',
      description: pubspec?['description'] as String? ??
          'Dart/Flutter package from pub.dev.',
      repositoryUrl: pubspec?['repository'] as String? ??
          'https://pub.dev/packages/$pkg',
      latestVersion: entries.first.version,
      releases: entries,
      sourceType: DataSourceType.pubDev,
      fetchedAt: DateTime.now(),
    );
  }
}

class NpmSource implements ChangelogSource {
  NpmSource({
    required HttpClientFactory httpClient,
    SemVerAnalyzer analyzer = const SemVerAnalyzer(),
  })  : _http = httpClient,
        _analyzer = analyzer;

  final HttpClientFactory _http;
  final SemVerAnalyzer _analyzer;

  @override
  DataSourceType get sourceType => DataSourceType.npm;

  @override
  bool supports(String query, {String? ecosystem}) =>
      ecosystem == null || ecosystem == 'auto' || ecosystem == 'npm';

  @override
  Future<ChangelogProject?> fetchProject(
    String query, {
    String? ecosystem,
    String? githubToken,
  }) async {
    final pkg = query.trim();
    final uri = Uri.parse(
      '${ApiConfig.npmRegistryBaseUrl}/${Uri.encodeComponent(pkg)}',
    );
    final response = await _http.get(uri);

    if (response.statusCode == 404) return null;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('npm HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final timeMap = decoded['time'] as Map<String, dynamic>? ?? const {};
    final versionKeys = timeMap.keys
        .where((k) => k != 'created' && k != 'modified')
        .toList()
        .reversed
        .take(20);

    final entries = versionKeys.map((ver) {
      final date = DateTime.tryParse(timeMap[ver] as String? ?? '');
      return ReleaseEntry(
        version: ver,
        releaseDate: date,
        bumpType: _analyzer.classifyBump(ver),
        changes: [
          ChangeItem(
            category: ChangeCategory.changed,
            description: 'Published v$ver to npm registry.',
          ),
        ],
      );
    }).toList();

    if (entries.isEmpty) return null;

    return ChangelogProject(
      id: 'npm:$pkg'.toLowerCase(),
      name: decoded['name'] as String? ?? pkg,
      ecosystem: 'npm',
      description:
          decoded['description'] as String? ?? 'Package from npm registry.',
      latestVersion: entries.first.version,
      releases: entries,
      sourceType: DataSourceType.npm,
      fetchedAt: DateTime.now(),
    );
  }
}

class PyPiSource implements ChangelogSource {
  PyPiSource({
    required HttpClientFactory httpClient,
    SemVerAnalyzer analyzer = const SemVerAnalyzer(),
  })  : _http = httpClient,
        _analyzer = analyzer;

  final HttpClientFactory _http;
  final SemVerAnalyzer _analyzer;

  @override
  DataSourceType get sourceType => DataSourceType.pypi;

  @override
  bool supports(String query, {String? ecosystem}) =>
      !query.trim().contains('/') &&
      (ecosystem == null || ecosystem == 'auto' || ecosystem == 'pypi');

  @override
  Future<ChangelogProject?> fetchProject(
    String query, {
    String? ecosystem,
    String? githubToken,
  }) async {
    final pkg = query.trim().toLowerCase();
    final uri = Uri.parse('${ApiConfig.pypiBaseUrl}/$pkg/json');
    final response = await _http.get(uri);

    if (response.statusCode == 404) return null;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('PyPI HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final info = decoded['info'] as Map<String, dynamic>? ?? const {};
    final releasesMap =
        decoded['releases'] as Map<String, dynamic>? ?? const {};

    final entries = releasesMap.keys.toList().reversed.take(20).map((ver) {
      final files = releasesMap[ver] as List<dynamic>? ?? const [];
      final firstFile =
          files.isNotEmpty ? files.first as Map<String, dynamic> : null;
      final uploadDate = DateTime.tryParse(
        firstFile?['upload_time_iso_8601'] as String? ?? '',
      );
      return ReleaseEntry(
        version: ver,
        releaseDate: uploadDate,
        bumpType: _analyzer.classifyBump(ver),
        changes: [
          ChangeItem(
            category: ChangeCategory.changed,
            description: 'Published v$ver on PyPI.',
          ),
        ],
      );
    }).toList();

    if (entries.isEmpty) return null;

    return ChangelogProject(
      id: 'pypi:$pkg',
      name: info['name'] as String? ?? pkg,
      ecosystem: 'pypi',
      description: info['summary'] as String? ?? 'Python package from PyPI.',
      repositoryUrl: info['project_url'] as String?,
      latestVersion: info['version'] as String? ?? entries.first.version,
      releases: entries,
      sourceType: DataSourceType.pypi,
      fetchedAt: DateTime.now(),
    );
  }
}
