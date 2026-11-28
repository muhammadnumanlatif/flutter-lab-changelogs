import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/circuit_breaker.dart';
import '../../../core/storage/local_cache_store.dart';
import '../domain/change_category.dart';
import '../domain/changelog_project.dart';
import 'changelog_source.dart';

/// Orchestrates Tier 1 (Changelogs.md) -> Tier 2 (GitHub) -> Tier 3 (deps.dev /
/// pub.dev / npm / PyPI) -> Tier 4 (LocalCacheStore + starter_projects.json).
class SmartChangelogRepository {
  SmartChangelogRepository({
    required List<ChangelogSource> sources,
    required CircuitBreaker circuitBreaker,
    required LocalCacheStore cacheStore,
    AssetBundle? assetBundle,
  })  : _sources = sources,
        _circuitBreaker = circuitBreaker,
        _cacheStore = cacheStore,
        _assetBundle = assetBundle ?? rootBundle;

  final List<ChangelogSource> _sources;
  final CircuitBreaker _circuitBreaker;
  final LocalCacheStore _cacheStore;
  final AssetBundle _assetBundle;

  /// Loads the bundled offline starter catalog from assets.
  Future<List<ChangelogProject>> loadStarterProjects() async {
    final raw =
        await _assetBundle.loadString(ApiConfig.starterSeedAssetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final items = decoded['projects'] as List<dynamic>? ?? const [];
    return items
        .map((e) => ChangelogProject.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Fetches a project using circuit-breaker-protected multi-API switchover.
  Future<ChangelogProject?> fetchProject(
    String query, {
    String? ecosystem,
    bool forceRefresh = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;

    final routingMode = await _cacheStore.getRoutingMode();

    if (!forceRefresh) {
      final cached = await _readFromCache(trimmed, ecosystem);
      if (cached != null) {
        return cached.copyWith(sourceType: DataSourceType.localCache);
      }
    }

    if (routingMode != FetchRoutingMode.offlineOnly) {
      final githubToken = await _cacheStore.getGithubToken();

      for (final source in _sources) {
        if (routingMode == FetchRoutingMode.forceAlternativeApis &&
            source.sourceType == DataSourceType.changelogsMd) {
          continue;
        }
        if (!source.supports(trimmed, ecosystem: ecosystem)) continue;
        if (!_circuitBreaker.canAttempt(source.sourceType)) continue;

        final stopwatch = Stopwatch()..start();
        try {
          final result = await source.fetchProject(
            trimmed,
            ecosystem: ecosystem,
            githubToken: githubToken,
          );
          stopwatch.stop();
          _circuitBreaker.recordSuccess(
            source.sourceType,
            latency: stopwatch.elapsed,
          );

          if (result != null) {
            await _cacheStore.saveProject(result);
            return result;
          }
        } catch (error) {
          stopwatch.stop();
          _circuitBreaker.recordFailure(
            source.sourceType,
            error: error.toString(),
            latency: stopwatch.elapsed,
          );
        }
      }
    }

    // Tier 4a: Stale local cache fallback when live providers are offline.
    final staleCached =
        await _readFromCache(trimmed, ecosystem, ignoreTtl: true);
    if (staleCached != null) {
      return staleCached.copyWith(sourceType: DataSourceType.localCache);
    }

    // Tier 4b: Match against bundled seed catalog.
    final seedProjects = await loadStarterProjects();
    final lower = trimmed.toLowerCase();
    for (final project in seedProjects) {
      if (project.id.toLowerCase() == lower ||
          project.name.toLowerCase() == lower) {
        return project;
      }
    }
    return null;
  }

  /// Returns live health & latency snapshots for every registered source.
  List<ProviderHealthSnapshot> getProviderHealthSnapshots() {
    return _sources
        .map((s) => _circuitBreaker.snapshotOf(s.sourceType))
        .toList();
  }

  Future<ChangelogProject?> _readFromCache(
    String query,
    String? ecosystem, {
    bool ignoreTtl = false,
  }) async {
    final candidates = <String>[
      query,
      if (ecosystem != null) '$ecosystem:$query',
      if (ecosystem == 'pub.dev') 'pub:$query',
    ];
    for (final key in candidates) {
      final cached = await _cacheStore.readProject(key, ignoreTtl: ignoreTtl);
      if (cached != null) return cached;
    }
    return null;
  }
}
