import 'dart:convert';

import '../../../core/config/api_config.dart';
import '../../../core/network/http_client_factory.dart';
import '../../../core/parser/keep_a_changelog_parser.dart';
import '../../../core/parser/semver_analyzer.dart';
import '../domain/change_category.dart';
import '../domain/changelog_project.dart';
import '../domain/release_entry.dart';
import 'changelog_source.dart';

/// Tier 1 primary adapter for the Changelogs.md API.
class ChangelogsMdSource implements ChangelogSource {
  ChangelogsMdSource({
    required HttpClientFactory httpClient,
    KeepAChangelogParser parser = const KeepAChangelogParser(),
    SemVerAnalyzer analyzer = const SemVerAnalyzer(),
  })  : _http = httpClient,
        _parser = parser,
        _analyzer = analyzer;

  final HttpClientFactory _http;
  final KeepAChangelogParser _parser;
  final SemVerAnalyzer _analyzer;

  @override
  DataSourceType get sourceType => DataSourceType.changelogsMd;

  @override
  bool supports(String query, {String? ecosystem}) => query.trim().isNotEmpty;

  @override
  Future<ChangelogProject?> fetchProject(
    String query, {
    String? ecosystem,
    String? githubToken,
  }) async {
    final slug = query.trim().toLowerCase();
    final uri = Uri.parse('${ApiConfig.changelogsMdBaseUrl}/api/v1/$slug');
    final response = await _http.get(uri);

    if (response.statusCode == 404) return null;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Changelogs.md HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Unexpected Changelogs.md payload');
    }

    final rawMd = decoded['markdown'] as String? ??
        decoded['changelog'] as String? ??
        '';
    final List<ReleaseEntry> releases;
    if (rawMd.isNotEmpty) {
      releases = _parser.parse(rawMd);
    } else {
      final rawReleases = decoded['releases'] as List<dynamic>? ?? const [];
      releases = rawReleases.map((item) {
        final map = item as Map<String, dynamic>;
        final version = map['version'] as String? ?? '0.0.0';
        final body = map['notes'] as String? ?? map['body'] as String? ?? '';
        final parsed = _parser.parse('## [$version]\n$body');
        if (parsed.isNotEmpty) return parsed.first;
        return ReleaseEntry(
          version: version,
          releaseDate: DateTime.tryParse(map['date'] as String? ?? ''),
          bumpType: _analyzer.classifyBump(version),
          changes: body.isEmpty
              ? const []
              : [
                  ChangeItem(
                    category: ChangeCategory.changed,
                    description: body,
                    isBreaking: _analyzer.isBreakingText(body),
                    isSecurityRelated: _analyzer.isSecurityText(body),
                  ),
                ],
          rawMarkdown: body,
        );
      }).toList();
    }

    if (releases.isEmpty) return null;

    return ChangelogProject(
      id: slug,
      name: decoded['name'] as String? ?? slug,
      ecosystem: ecosystem ?? (decoded['ecosystem'] as String? ?? 'github'),
      description: decoded['description'] as String? ??
          'Fetched from Changelogs.md structured API.',
      repositoryUrl: decoded['repository'] as String?,
      latestVersion: releases.first.version,
      releases: releases,
      sourceType: DataSourceType.changelogsMd,
      fetchedAt: DateTime.now(),
    );
  }
}
