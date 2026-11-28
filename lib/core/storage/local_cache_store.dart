import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/projects/domain/changelog_project.dart';
import '../config/api_config.dart';

/// Manual routing mode selectable in API Diagnostics.
enum FetchRoutingMode {
  auto('Auto (Changelogs.md -> Free APIs)'),
  forceAlternativeApis('Force Alternative Free APIs'),
  offlineOnly('Offline Cache Only');

  const FetchRoutingMode(this.label);

  final String label;
}

/// Persistent local cache for projects, watchlist IDs, and user preferences.
class LocalCacheStore {
  LocalCacheStore({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  static const String _cachePrefix = 'changelog_cache_v1_';
  static const String _watchlistKey = 'watchlist_ids_v1';
  static const String _routingModeKey = 'routing_mode_v1';
  static const String _githubPatKey = 'github_pat_v1';

  Future<SharedPreferences> get _instance async =>
      _prefs ??= await SharedPreferences.getInstance();

  String _normalizeKey(String projectId) =>
      '$_cachePrefix${projectId.trim().toLowerCase()}';

  Future<void> saveProject(ChangelogProject project) async {
    final prefs = await _instance;
    final payload = jsonEncode({
      'cachedAt': DateTime.now().toIso8601String(),
      'project': project.toJson(),
    });
    await prefs.setString(_normalizeKey(project.id), payload);
  }

  Future<ChangelogProject?> readProject(
    String projectId, {
    bool ignoreTtl = false,
  }) async {
    final prefs = await _instance;
    final raw = prefs.getString(_normalizeKey(projectId));
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final cachedAt =
          DateTime.tryParse(decoded['cachedAt'] as String? ?? '');
      if (!ignoreTtl &&
          cachedAt != null &&
          DateTime.now().difference(cachedAt) > ApiConfig.cacheTtl) {
        return null;
      }
      final projectMap = decoded['project'] as Map<String, dynamic>?;
      if (projectMap == null) return null;
      return ChangelogProject.fromJson(projectMap);
    } on FormatException {
      return null;
    }
  }

  Future<List<String>> getWatchlistIds() async {
    final prefs = await _instance;
    return prefs.getStringList(_watchlistKey) ?? const [];
  }

  Future<void> setWatchlistIds(List<String> ids) async {
    final prefs = await _instance;
    await prefs.setStringList(_watchlistKey, ids);
  }

  Future<FetchRoutingMode> getRoutingMode() async {
    final prefs = await _instance;
    final raw = prefs.getString(_routingModeKey);
    return FetchRoutingMode.values.firstWhere(
      (m) => m.name == raw,
      orElse: () => FetchRoutingMode.auto,
    );
  }

  Future<void> setRoutingMode(FetchRoutingMode mode) async {
    final prefs = await _instance;
    await prefs.setString(_routingModeKey, mode.name);
  }

  Future<String?> getGithubToken() async {
    final prefs = await _instance;
    return prefs.getString(_githubPatKey);
  }

  Future<void> setGithubToken(String? token) async {
    final prefs = await _instance;
    if (token == null || token.trim().isEmpty) {
      await prefs.remove(_githubPatKey);
    } else {
      await prefs.setString(_githubPatKey, token.trim());
    }
  }

  Future<void> clearProjectCache() async {
    final prefs = await _instance;
    final keys =
        prefs.getKeys().where((k) => k.startsWith(_cachePrefix)).toList();
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}
