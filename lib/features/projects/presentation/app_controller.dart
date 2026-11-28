import 'package:flutter/material.dart';

import '../../../core/network/circuit_breaker.dart';
import '../../../core/network/http_client_factory.dart';
import '../../../core/parser/semver_analyzer.dart';
import '../../../core/storage/local_cache_store.dart';
import '../data/changelogs_md_source.dart';
import '../data/deps_dev_source.dart';
import '../data/github_source.dart';
import '../data/registry_sources.dart';
import '../data/smart_changelog_repo.dart';
import '../domain/change_category.dart';
import '../domain/changelog_project.dart';
import '../domain/upgrade_impact_report.dart';

/// Application state coordinator for projects, watchlist, routing, and theme.
class AppController extends ChangeNotifier {
  AppController({
    SmartChangelogRepository? repository,
    LocalCacheStore? cacheStore,
    CircuitBreaker? circuitBreaker,
    SemVerAnalyzer analyzer = const SemVerAnalyzer(),
  })  : _cacheStore = cacheStore ?? LocalCacheStore(),
        _circuitBreaker = circuitBreaker ?? CircuitBreaker(),
        _analyzer = analyzer {
    _repository = repository ?? _defaultRepository();
  }

  final LocalCacheStore _cacheStore;
  final CircuitBreaker _circuitBreaker;
  final SemVerAnalyzer _analyzer;
  late final SmartChangelogRepository _repository;

  SmartChangelogRepository _defaultRepository() {
    final httpFactory = HttpClientFactory();
    return SmartChangelogRepository(
      sources: [
        ChangelogsMdSource(httpClient: httpFactory),
        GitHubSource(httpClient: httpFactory),
        PubDevSource(httpClient: httpFactory),
        NpmSource(httpClient: httpFactory),
        PyPiSource(httpClient: httpFactory),
        DepsDevSource(httpClient: httpFactory),
      ],
      circuitBreaker: _circuitBreaker,
      cacheStore: _cacheStore,
    );
  }

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  List<ChangelogProject> _projects = const [];
  List<ChangelogProject> get projects => _projects;

  Set<String> _watchlistIds = const {};
  Set<String> get watchlistIds => _watchlistIds;

  FetchRoutingMode _routingMode = FetchRoutingMode.auto;
  FetchRoutingMode get routingMode => _routingMode;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _statusMessage;
  String? get statusMessage => _statusMessage;

  DataSourceType _activeSource = DataSourceType.bundledSeed;
  DataSourceType get activeSource => _activeSource;

  bool get isChangelogsMdDegraded =>
      _circuitBreaker.stateOf(DataSourceType.changelogsMd) !=
          CircuitState.closed ||
      _routingMode == FetchRoutingMode.forceAlternativeApis;

  List<ProviderHealthSnapshot> get providerSnapshots =>
      _repository.getProviderHealthSnapshots();

  List<ChangelogProject> get watchlistProjects =>
      _projects.where((p) => _watchlistIds.contains(p.id)).toList();

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final seed = await _repository.loadStarterProjects();
      final savedWatchlist = await _cacheStore.getWatchlistIds();
      _routingMode = await _cacheStore.getRoutingMode();
      _projects = seed;
      _watchlistIds = savedWatchlist.isEmpty && seed.isNotEmpty
          ? {seed.first.id}
          : savedWatchlist.toSet();
      _activeSource = seed.isNotEmpty
          ? seed.first.sourceType
          : DataSourceType.bundledSeed;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  Future<void> searchProject(
    String query, {
    String? ecosystem,
    bool forceRefresh = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    _isLoading = true;
    _statusMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchProject(
        trimmed,
        ecosystem: ecosystem == 'auto' ? null : ecosystem,
        forceRefresh: forceRefresh,
      );
      if (result != null) {
        _activeSource = result.sourceType;
        final updated = List<ChangelogProject>.from(_projects)
          ..removeWhere((p) => p.id.toLowerCase() == result.id.toLowerCase())
          ..insert(0, result);
        _projects = updated;
      } else {
        _statusMessage =
            'No changelog found for "$trimmed" across active providers.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshProject(ChangelogProject project) async {
    await searchProject(
      project.id.contains(':') ? project.name : project.id,
      ecosystem: project.ecosystem,
      forceRefresh: true,
    );
  }

  Future<void> toggleWatchlist(String projectId) async {
    final next = Set<String>.from(_watchlistIds);
    if (!next.add(projectId)) {
      next.remove(projectId);
    }
    _watchlistIds = next;
    await _cacheStore.setWatchlistIds(next.toList());
    notifyListeners();
  }

  Future<void> setRoutingMode(FetchRoutingMode mode) async {
    _routingMode = mode;
    await _cacheStore.setRoutingMode(mode);
    notifyListeners();
  }

  Future<void> setGithubToken(String? token) async {
    await _cacheStore.setGithubToken(token);
    notifyListeners();
  }

  void resetCircuits() {
    _circuitBreaker.resetAll();
    notifyListeners();
  }

  Future<void> clearCache() async {
    await _cacheStore.clearProjectCache();
    _statusMessage = 'Local cache cleared.';
    notifyListeners();
  }

  UpgradeImpactReport buildUpgradeImpact({
    required ChangelogProject project,
    required String fromVersion,
    required String toVersion,
  }) {
    return _analyzer.generateUpgradeImpact(
      projectName: project.name,
      fromVersion: fromVersion,
      toVersion: toVersion,
      releases: project.releases,
    );
  }
}
