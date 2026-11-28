import 'dart:convert';

import '../../../core/config/api_config.dart';
import '../../../core/network/http_client_factory.dart';
import '../../../core/parser/keep_a_changelog_parser.dart';
import '../../../core/parser/semver_analyzer.dart';
import '../domain/change_category.dart';
import '../domain/changelog_project.dart';
import '../domain/release_entry.dart';
import 'changelog_source.dart';

/// Tier 2 free fallback adapter using raw GitHub CHANGELOG.md and GitHub Releases.
class GitHubSource implements ChangelogSource {
  GitHubSource({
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
  DataSourceType get sourceType => DataSourceType.github;

  @override
  bool supports(String query, {String? ecosystem}) {
    if (ecosystem != null &&
        ecosystem != 'auto' &&
        ecosystem != 'github') {
      return false;
    }
    return query.trim().contains('/');
  }

  @override
  Future<ChangelogProject?> fetchProject(
    String query, {
    String? ecosystem,
    String? githubToken,
  }) async {
    final repoPath = query.trim();
    if (!repoPath.contains('/')) return null;

    // 1. Try raw CHANGELOG.md on main/master branches first.
    final rawReleases = await _tryFetchRawChangelog(repoPath);
    if (rawReleases.isNotEmpty) {
      return ChangelogProject(
        id: repoPath.toLowerCase(),
        name: repoPath.split('/').last,
        ecosystem: 'github',
        description: 'Parsed from raw CHANGELOG.md on GitHub.',
        repositoryUrl: 'https://github.com/$repoPath',
        latestVersion: rawReleases.first.version,
        releases: rawReleases,
        sourceType: DataSourceType.github,
        fetchedAt: DateTime.now(),
      );
    }

    // 2. Fall back to GitHub Releases REST API.
    final releasesUri = Uri.parse(
      '${ApiConfig.githubApiBaseUrl}/repos/$repoPath/releases?per_page=15',
    );
    final response = await _http.get(releasesUri, githubToken: githubToken);
    if (response.statusCode == 404) return null;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('GitHub Releases HTTP ${response.statusCode}');
    }

    final list = jsonDecode(response.body) as List<dynamic>;
    final entries = <ReleaseEntry>[];

    for (final raw in list) {
      final map = raw as Map<String, dynamic>;
      final tag = (map['tag_name'] as String? ?? '')
          .replaceFirst(RegExp(r'^[vV]'), '');
      if (tag.isEmpty) continue;

      final body = map['body'] as String? ?? '';
      final parsed = _parser.parse('## [$tag]\n$body');
      final date = DateTime.tryParse(map['published_at'] as String? ?? '');

      if (parsed.isNotEmpty && parsed.first.changes.isNotEmpty) {
        final first = parsed.first;
        entries.add(
          ReleaseEntry(
            version: tag,
            releaseDate: date,
            bumpType: _analyzer.classifyBump(tag),
            changes: first.changes,
            rawMarkdown: body,
            hasBreakingChanges: first.hasBreakingChanges,
            hasSecurityFixes: first.hasSecurityFixes,
          ),
        );
      } else {
        entries.add(
          ReleaseEntry(
            version: tag,
            releaseDate: date,
            bumpType: _analyzer.classifyBump(tag),
            changes: body.trim().isEmpty
                ? const []
                : [
                    ChangeItem(
                      category: ChangeCategory.changed,
                      description: body.split('\n').first.trim(),
                      isBreaking: _analyzer.isBreakingText(body),
                      isSecurityRelated: _analyzer.isSecurityText(body),
                    ),
                  ],
            rawMarkdown: body,
            hasBreakingChanges: _analyzer.isBreakingText(body),
            hasSecurityFixes: _analyzer.isSecurityText(body),
          ),
        );
      }
    }

    if (entries.isEmpty) return null;

    return ChangelogProject(
      id: repoPath.toLowerCase(),
      name: repoPath.split('/').last,
      ecosystem: 'github',
      description: 'Fetched from GitHub Releases REST API.',
      repositoryUrl: 'https://github.com/$repoPath',
      latestVersion: entries.first.version,
      releases: entries,
      sourceType: DataSourceType.github,
      fetchedAt: DateTime.now(),
    );
  }

  Future<List<ReleaseEntry>> _tryFetchRawChangelog(String repoPath) async {
    const branches = ['main', 'master'];
    const filenames = ['CHANGELOG.md', 'CHANGES.md', 'HISTORY.md'];

    for (final branch in branches) {
      for (final file in filenames) {
        final uri = Uri.parse(
          '${ApiConfig.githubRawBaseUrl}/$repoPath/$branch/$file',
        );
        try {
          final response = await _http.get(uri);
          if (response.statusCode == 200 && response.body.trim().isNotEmpty) {
            final parsed = _parser.parse(response.body);
            if (parsed.isNotEmpty) return parsed;
          }
        } catch (_) {
          // Try next candidate filename/branch before falling back to Releases API.
        }
      }
    }
    return const [];
  }
}
